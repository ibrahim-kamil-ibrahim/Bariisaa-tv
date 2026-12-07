import crypto from 'crypto';
import prisma from '../../config/database';
import { AppError } from '../../middleware/errorHandler';
import { stripeConfig } from '../../config/payment';
import logger from '../../utils/logger';
import Stripe from 'stripe';
import {
  CHECHEPAY_PROVIDER,
  amountMatches,
  isChechepayConfigured,
  isChechepayWebhookConfigured,
  verifyTransaction as verifyChechepayTransaction,
  verifyWebhookSignature,
  type ChechepayVerification,
  type ChechepayWebhookPayload,
} from './chechepay.service';

export async function validateCoupon(code: string, planId: string, userId: string) {
  const coupon = await prisma.coupon.findUnique({
    where: { code },
  });

  if (!coupon) {
    throw new AppError('Invalid coupon code', 404);
  }

  if (!coupon.isActive) {
    throw new AppError('Coupon is no longer active', 400);
  }

  if (coupon.expiresAt && coupon.expiresAt < new Date()) {
    throw new AppError('Coupon has expired', 400);
  }

  if (coupon.maxUses && coupon.usedCount >= coupon.maxUses) {
    throw new AppError('Coupon usage limit reached', 400);
  }

  const usageCount = await prisma.couponUsage.count({
    where: { couponId: coupon.id, userId },
  });

  if (usageCount >= coupon.perUserLimit) {
    throw new AppError('You have already used this coupon', 400);
  }

  if (coupon.applicablePlans) {
    const applicablePlans = coupon.applicablePlans as string[];
    if (!applicablePlans.includes(planId)) {
      throw new AppError('Coupon not applicable to this plan', 400);
    }
  }

  const plan = await prisma.subscriptionPlan.findUnique({
    where: { id: planId },
  });

  if (!plan) {
    throw new AppError('Plan not found', 404);
  }

  let discountAmount: number;
  let finalAmount: number;

  if (coupon.discountType === 'PERCENTAGE') {
    discountAmount = plan.price * (coupon.discountValue / 100);
    finalAmount = plan.price - discountAmount;
  } else {
    discountAmount = Math.min(coupon.discountValue, plan.price);
    finalAmount = Math.max(0, plan.price - coupon.discountValue);
  }

  return {
    couponId: coupon.id,
    code: coupon.code,
    discountType: coupon.discountType,
    discountValue: coupon.discountValue,
    discountAmount: Math.round(discountAmount * 100) / 100,
    originalAmount: plan.price,
    finalAmount: Math.round(finalAmount * 100) / 100,
    currency: plan.currency,
  };
}

export async function handleStripeWebhook(payload: Buffer, signature: string) {
  const stripe = new Stripe(stripeConfig.secretKey, {
    apiVersion: '2025-02-24.acacia',
  });

  const event = stripe.webhooks.constructEvent(
    payload,
    signature,
    stripeConfig.webhookSecret
  );

  if (event.type === 'payment_intent.succeeded') {
    const paymentIntent = event.data.object as Stripe.PaymentIntent;
    const paymentId = paymentIntent.metadata?.paymentId;

    if (paymentId) {
      const payment = await prisma.payment.findUnique({
        where: { id: paymentId },
        include: { subscription: true },
      });

      if (payment && payment.status === 'PENDING') {
        await prisma.$transaction([
          prisma.payment.update({
            where: { id: paymentId },
            data: {
              status: 'COMPLETED',
              gatewayTransactionId: paymentIntent.id,
            },
          }),
          ...(payment.subscription
            ? [
                prisma.subscription.update({
                  where: { id: payment.subscription.id },
                  data: { status: 'ACTIVE' },
                }),
              ]
            : []),
          ...(payment.couponId
            ? [
                prisma.coupon.update({
                  where: { id: payment.couponId },
                  data: { usedCount: { increment: 1 } },
                }),
                prisma.couponUsage.create({
                  data: {
                    couponId: payment.couponId,
                    userId: payment.userId,
                    paymentId: payment.id,
                  },
                }),
              ]
            : []),
        ]);
      }
    }
  } else if (event.type === 'payment_intent.payment_failed') {
    const paymentIntent = event.data.object as Stripe.PaymentIntent;
    const paymentId = paymentIntent.metadata?.paymentId;

    if (paymentId) {
      const payment = await prisma.payment.findUnique({
        where: { id: paymentId },
        include: { subscription: true },
      });

      if (payment && payment.status === 'PENDING') {
        await prisma.$transaction([
          prisma.payment.update({
            where: { id: paymentId },
            data: {
              status: 'FAILED',
              metadata: {
                failureReason: paymentIntent.last_payment_error?.message || 'Payment failed',
              },
            },
          }),
          ...(payment.subscription
            ? [
                prisma.subscription.update({
                  where: { id: payment.subscription.id },
                  data: { status: 'CANCELLED' },
                }),
              ]
            : []),
        ]);
      }
    }
  }

  return { received: true };
}

// ─────────────────────────────────────────────────────────────────────────────
// ChechePay
// ─────────────────────────────────────────────────────────────────────────────

interface ChechepayPaymentRecord {
  id: string;
  userId: string;
  amount: number;
  currency: string;
  gateway: string;
  gatewayTransactionId: string | null;
  txRef: string | null;
  status: string;
  couponId: string | null;
  metadata: unknown;
  expiresAt: Date | null;
  subscription?: {
    id: string;
    status: string;
    startDate: Date;
    endDate: Date;
    plan: { durationMonths: number };
  } | null;
}

function asRecord(value: unknown): Record<string, any> {
  return value && typeof value === 'object' && !Array.isArray(value)
    ? (value as Record<string, any>)
    : {};
}

function addMonths(date: Date, months: number): Date {
  const result = new Date(date.getTime());
  const day = result.getDate();
  result.setMonth(result.getMonth() + months);
  // Clamp overflow (e.g. Jan 31 + 1 month → Feb 28/29).
  if (result.getDate() < day) result.setDate(0);
  return result;
}

/** Amounts we recorded when the checkout was initialized. */
function expectedChechepayAmounts(payment: ChechepayPaymentRecord): string[] {
  const metadata = asRecord(payment.metadata);
  return [metadata.totalAmount, metadata.quotedAmount, payment.amount.toFixed(2)]
    .filter((v): v is string => typeof v === 'string' && v.length > 0);
}

function assertChechepayAmount(
  payment: ChechepayPaymentRecord,
  verification: ChechepayVerification
): void {
  const paymentCurrency = payment.currency.toUpperCase();
  if (verification.currency && verification.currency !== paymentCurrency) {
    throw new AppError('ChechePay currency does not match the payment', 409);
  }
  if (!amountMatches(verification.amount, expectedChechepayAmounts(payment))) {
    throw new AppError('ChechePay amount does not match the payment', 409);
  }
}

/** Marks a verified ChechePay payment as paid and activates its subscription. */
async function activateChechepayPayment(paymentId: string, verification: ChechepayVerification) {
  return prisma.$transaction(async (tx) => {
    const payment = (await tx.payment.findUnique({
      where: { id: paymentId },
      include: { subscription: { include: { plan: true } } },
    })) as ChechepayPaymentRecord | null;

    if (!payment) throw new AppError('Payment not found', 404);
    if (payment.status === 'COMPLETED') {
      return { alreadyProcessed: true, payment, subscription: payment.subscription ?? null };
    }
    if (payment.status !== 'PENDING') {
      throw new AppError(`Payment is ${payment.status} and cannot be completed`, 409);
    }

    const now = new Date();
    const metadata = asRecord(payment.metadata);
    const updated = await tx.payment.update({
      where: { id: payment.id },
      data: {
        status: 'COMPLETED',
        paidAt: now,
        providerStatus: verification.status,
        gatewayTransactionId: verification.transactionId || payment.gatewayTransactionId,
        metadata: {
          ...metadata,
          verifiedAt: now.toISOString(),
          verifiedStatus: verification.status,
          verifiedAmount: verification.amount,
          verifiedCurrency: verification.currency,
          paymentType: verification.paymentType,
        },
      },
    });

    let subscription = payment.subscription ?? null;
    if (payment.subscription) {
      // Renewals extend an existing active subscription instead of resetting it.
      const isExtension =
        payment.subscription.status === 'ACTIVE' && payment.subscription.endDate > now;
      const startDate = isExtension ? payment.subscription.startDate : now;
      const endDate = addMonths(
        isExtension ? payment.subscription.endDate : now,
        payment.subscription.plan.durationMonths
      );

      subscription = (await tx.subscription.update({
        where: { id: payment.subscription.id },
        data: { status: 'ACTIVE', startDate, endDate },
      })) as any;
    }

    if (payment.couponId) {
      const alreadyCounted = await tx.couponUsage.findFirst({
        where: { paymentId: payment.id },
      });
      if (!alreadyCounted) {
        await tx.coupon.update({
          where: { id: payment.couponId },
          data: { usedCount: { increment: 1 } },
        });
        await tx.couponUsage.create({
          data: {
            couponId: payment.couponId,
            userId: payment.userId,
            paymentId: payment.id,
          },
        });
      }
    }

    await tx.transactionLog.create({
      data: {
        paymentId: payment.id,
        userId: payment.userId,
        gateway: CHECHEPAY_PROVIDER,
        eventType: 'payment.completed',
        amount: payment.amount,
        currency: payment.currency,
        gatewayTxId: verification.transactionId || payment.gatewayTransactionId,
        status: 'SUCCESS',
      },
    });

    logger.info(
      `ChechePay payment completed paymentId=${payment.id} txRef=${payment.txRef ?? 'n/a'}`
    );

    return { alreadyProcessed: false, payment: updated, subscription };
  });
}

async function markChechepayFailed(
  paymentId: string,
  providerStatus: string,
  event?: ChechepayWebhookPayload
) {
  return prisma.$transaction(async (tx) => {
    const payment = (await tx.payment.findUnique({
      where: { id: paymentId },
      include: { subscription: true },
    })) as ChechepayPaymentRecord | null;

    if (!payment) throw new AppError('Payment not found', 404);
    if (['COMPLETED', 'FAILED', 'EXPIRED', 'REFUNDED'].includes(payment.status)) {
      return { alreadyProcessed: true, payment };
    }

    const metadata = asRecord(payment.metadata);
    const updated = await tx.payment.update({
      where: { id: payment.id },
      data: {
        status: 'FAILED',
        providerStatus,
        failureReason: providerStatus,
        metadata: {
          ...metadata,
          failedAt: new Date().toISOString(),
          lastEvent: event?.event ?? null,
          lastProviderStatus: providerStatus,
        },
      },
    });

    if (payment.subscription) {
      await tx.subscription.update({
        where: { id: payment.subscription.id },
        data: { status: 'CANCELLED' },
      });
    }

    await tx.transactionLog.create({
      data: {
        paymentId: payment.id,
        userId: payment.userId,
        gateway: CHECHEPAY_PROVIDER,
        eventType: 'payment.failed',
        amount: payment.amount,
        currency: payment.currency,
        gatewayTxId: payment.gatewayTransactionId,
        status: 'FAILED',
      },
    });

    logger.warn(
      `ChechePay payment failed paymentId=${payment.id} txRef=${payment.txRef ?? 'n/a'} status=${providerStatus}`
    );

    return { alreadyProcessed: false, payment: updated };
  });
}

async function markChechepayExpired(paymentId: string) {
  return prisma.$transaction(async (tx) => {
    const payment = (await tx.payment.findUnique({
      where: { id: paymentId },
      include: { subscription: true },
    })) as ChechepayPaymentRecord | null;

    if (!payment) throw new AppError('Payment not found', 404);
    if (payment.status !== 'PENDING') {
      return { alreadyProcessed: true, payment };
    }

    const metadata = asRecord(payment.metadata);
    const updated = await tx.payment.update({
      where: { id: payment.id },
      data: {
        status: 'EXPIRED',
        providerStatus: 'EXPIRED',
        failureReason: 'Checkout expired before payment was completed',
        metadata: { ...metadata, expiredAt: new Date().toISOString() },
      },
    });

    if (payment.subscription) {
      await tx.subscription.update({
        where: { id: payment.subscription.id },
        data: { status: 'CANCELLED' },
      });
    }

    await tx.transactionLog.create({
      data: {
        paymentId: payment.id,
        userId: payment.userId,
        gateway: CHECHEPAY_PROVIDER,
        eventType: 'payment.expired',
        amount: payment.amount,
        currency: payment.currency,
        status: 'FAILED',
      },
    });

    return { alreadyProcessed: false, payment: updated };
  });
}

function buildChechepayWebhookKey(payload: ChechepayWebhookPayload): string {
  const data = payload.data ?? {};
  return [
    payload.event ?? 'unknown',
    data.transaction_id ?? 'no-tx',
    data.tx_ref ?? 'no-ref',
    (data.status ?? '').toString().toUpperCase() || 'NO-STATUS',
    payload.created_at ?? '',
  ].join(':');
}

/**
 * Official ChechePay webhook handler.
 *
 * `X-Cheche-Signature` is HMAC-SHA256(raw body, signing secret). The payload is
 * never trusted on its own: successful events are re-verified server-to-server
 * before any subscription is activated.
 */
export async function handleChechepayWebhook(rawBody: Buffer, signature?: string) {
  if (!isChechepayConfigured() || !isChechepayWebhookConfigured()) {
    throw new AppError('ChechePay webhooks are not configured', 503);
  }
  if (!verifyWebhookSignature(rawBody, signature)) {
    logger.warn('ChechePay webhook rejected: invalid signature');
    throw new AppError('Invalid ChechePay webhook signature', 401);
  }

  let payload: ChechepayWebhookPayload;
  try {
    payload = JSON.parse(rawBody.toString('utf8')) as ChechepayWebhookPayload;
  } catch {
    throw new AppError('Invalid ChechePay webhook payload', 400);
  }
  if (!payload || typeof payload !== 'object' || !payload.event) {
    throw new AppError('Invalid ChechePay webhook payload', 400);
  }

  // Only payment events are relevant here; acknowledge the rest.
  if (!payload.event.startsWith('payment.')) {
    return { received: true, ignored: true };
  }

  const data = payload.data ?? {};
  const txRef = data.tx_ref ? String(data.tx_ref) : null;
  const transactionId = data.transaction_id ? String(data.transaction_id) : null;
  const providerStatus = String(data.status ?? '').toUpperCase();

  const payment = txRef
    ? await prisma.payment.findUnique({ where: { txRef } })
    : transactionId
      ? await prisma.payment.findUnique({ where: { gatewayTransactionId: transactionId } })
      : null;

  if (!payment) {
    // Unknown reference: acknowledge so ChechePay stops retrying, but never act.
    logger.warn(`ChechePay webhook for unknown payment tx_ref=${txRef ?? 'n/a'}`);
    return { received: true, ignored: true };
  }
  if (payment.gateway !== 'CHECHEPAY') {
    throw new AppError('Payment does not belong to ChechePay', 400);
  }

  // Duplicate / replay protection: one durable row per provider event.
  const eventKey = buildChechepayWebhookKey(payload);
  const existing = await prisma.paymentWebhookEvent.findUnique({ where: { eventKey } });
  if (existing?.processedAt) {
    return { received: true, duplicate: true };
  }

  let eventId = existing?.id;
  if (!eventId) {
    try {
      const created = await prisma.paymentWebhookEvent.create({
        data: {
          provider: CHECHEPAY_PROVIDER,
          eventKey,
          eventType: payload.event,
          transactionId,
          txRef,
          paymentId: payment.id,
          payload: payload as any,
        },
      });
      eventId = created.id;
    } catch (error) {
      if ((error as { code?: string })?.code === 'P2002') {
        return { received: true, duplicate: true };
      }
      throw error;
    }
  }

  try {
    if (payload.event === 'payment.succeeded') {
      const reference = payment.txRef || txRef;
      if (!reference) throw new AppError('Payment has no ChechePay reference', 409);

      // Never activate from the callback alone.
      const verification = await verifyChechepayTransaction(reference);
      if (verification.status !== 'SUCCEEDED') {
        logger.warn(
          `ChechePay webhook reported success but verification returned ${verification.status} (tx_ref=${reference})`
        );
        throw new AppError('ChechePay payment could not be verified yet', 409);
      }
      assertChechepayAmount(payment as unknown as ChechepayPaymentRecord, verification);
      await activateChechepayPayment(payment.id, verification);
    } else if (payload.event === 'payment.failed') {
      await markChechepayFailed(payment.id, providerStatus || 'FAILED', payload);
    } else if (payload.event === 'payment.canceled' || payload.event === 'payment.cancelled') {
      await markChechepayFailed(payment.id, 'CANCELLED', payload);
    } else if (payload.event === 'payment.expired') {
      await markChechepayExpired(payment.id);
    } else {
      logger.info(`ChechePay webhook ignored unsupported event=${payload.event}`);
    }

    await prisma.paymentWebhookEvent.update({
      where: { id: eventId },
      data: { processedAt: new Date() },
    });
  } catch (error) {
    // Keep processedAt null so a provider retry can finish the work.
    logger.error(
      `ChechePay webhook processing failed event=${payload.event} tx_ref=${txRef ?? 'n/a'}: ${
        (error as Error)?.message || 'unknown error'
      }`
    );
    throw error;
  }

  return { received: true };
}

/** Payment status for the mobile pending screen (owner only). */
export async function getPaymentStatus(paymentId: string, userId: string) {
  const load = () =>
    prisma.payment.findFirst({
      where: { id: paymentId, userId },
      include: { subscription: { include: { plan: true } } },
    });

  let payment = await load();
  if (!payment) throw new AppError('Payment not found', 404);

  if (payment.gateway === 'CHECHEPAY' && payment.status === 'PENDING') {
    if (payment.txRef) {
      try {
        const verification = await verifyChechepayTransaction(payment.txRef);
        if (verification.status === 'SUCCEEDED') {
          assertChechepayAmount(payment as unknown as ChechepayPaymentRecord, verification);
          await activateChechepayPayment(payment.id, verification);
        } else if (['FAILED', 'DECLINED', 'CANCELLED', 'CANCELED'].includes(verification.status)) {
          await markChechepayFailed(payment.id, verification.status);
        }
      } catch (error) {
        // Provider hiccup must not break the app; fall back to the local state.
        logger.warn(
          `ChechePay status check failed paymentId=${payment.id}: ${(error as Error)?.message || 'unknown error'}`
        );
      }
      payment = await load();
    }

    // Expiry is decided by our stored checkout window, independent of the
    // provider round-trip (expired transactions may return 404).
    if (
      payment &&
      payment.status === 'PENDING' &&
      payment.expiresAt &&
      payment.expiresAt.getTime() < Date.now()
    ) {
      await markChechepayExpired(payment.id);
      payment = await load();
    }
  }

  if (!payment) throw new AppError('Payment not found', 404);

  const metadata = asRecord(payment.metadata);
  return {
    paymentId: payment.id,
    gateway: payment.gateway,
    status: payment.status,
    providerStatus: payment.providerStatus,
    amount: payment.amount,
    currency: payment.currency,
    totalAmount: metadata.totalAmount ?? null,
    feeAmount: metadata.feeAmount ?? null,
    checkoutUrl: payment.checkoutUrl,
    expiresAt: payment.expiresAt ? payment.expiresAt.toISOString() : null,
    paidAt: payment.paidAt ? payment.paidAt.toISOString() : null,
    failureReason: payment.failureReason,
    isFinal: ['COMPLETED', 'FAILED', 'EXPIRED', 'REFUNDED'].includes(payment.status),
    subscription: payment.subscription
      ? {
          id: payment.subscription.id,
          status: payment.subscription.status,
          startDate: payment.subscription.startDate.toISOString(),
          endDate: payment.subscription.endDate.toISOString(),
          plan: {
            id: payment.subscription.plan.id,
            name: payment.subscription.plan.name,
            durationMonths: payment.subscription.plan.durationMonths,
            price: payment.subscription.plan.price,
            currency: payment.subscription.plan.currency,
          },
        }
      : null,
  };
}

export async function getPaymentHistory(userId: string, page: number, limit: number) {
  const skip = (page - 1) * limit;

  const [payments, total] = await Promise.all([
    prisma.payment.findMany({
      where: { userId },
      include: {
        subscription: {
          include: {
            plan: {
              select: { name: true, durationMonths: true },
            },
          },
        },
        coupon: {
          select: { code: true, discountType: true, discountValue: true },
        },
      },
      orderBy: { createdAt: 'desc' },
      skip,
      take: limit,
    }),
    prisma.payment.count({ where: { userId } }),
  ]);

  return { payments, total, page, limit };
}

export async function getPaymentById(paymentId: string, userId: string) {
  const payment = await prisma.payment.findFirst({
    where: { id: paymentId, userId },
    include: {
      subscription: {
        include: {
          plan: true,
        },
      },
      coupon: {
        select: { code: true, discountType: true, discountValue: true },
      },
    },
  });

  if (!payment) {
    throw new AppError('Payment not found', 404);
  }

  return payment;
}

export async function getAllPayments(
  page: number,
  limit: number,
  status?: string,
  gateway?: string
) {
  const skip = (page - 1) * limit;

  const where: any = {};
  if (status) where.status = status;
  if (gateway) where.gateway = gateway;

  const [payments, total] = await Promise.all([
    prisma.payment.findMany({
      where,
      include: {
        user: {
          select: { id: true, name: true, email: true },
        },
        subscription: {
          include: {
            plan: {
              select: { name: true, durationMonths: true },
            },
          },
        },
        coupon: {
          select: { code: true, discountType: true, discountValue: true },
        },
      },
      orderBy: { createdAt: 'desc' },
      skip,
      take: limit,
    }),
    prisma.payment.count({ where }),
  ]);

  return { payments, total, page, limit };
}

export async function refundPayment(paymentId: string) {
  const payment = await prisma.payment.findUnique({ where: { id: paymentId } });
  if (!payment) throw new AppError('Payment not found', 404);
  if (payment.status === 'REFUNDED') throw new AppError('Payment already refunded', 400);
  if (payment.status !== 'COMPLETED') throw new AppError('Only completed payments can be refunded', 400);

  const updated = await prisma.payment.update({
    where: { id: paymentId },
    data: { status: 'REFUNDED' },
  });

  return { payment: updated, message: 'Payment refunded successfully' };
}

export async function approveManualPayment(paymentId: string, adminNote?: string) {
  const payment = await prisma.payment.findUnique({
    where: { id: paymentId },
    include: { subscription: true },
  });
  if (!payment) throw new AppError('Payment not found', 404);
  if (payment.gateway !== 'MANUAL') throw new AppError('This is not a manual payment', 400);
  if (payment.status !== 'PENDING') throw new AppError('Payment is not pending', 400);

  const metadata = (payment.metadata as any) || {};

  await prisma.$transaction([
    prisma.payment.update({
      where: { id: paymentId },
      data: {
        status: 'COMPLETED',
        metadata: {
          ...metadata,
          approvedAt: new Date().toISOString(),
          adminNote: adminNote || null,
        },
      },
    }),
    ...(payment.subscription
      ? [
          prisma.subscription.update({
            where: { id: payment.subscription.id },
            data: { status: 'ACTIVE' },
          }),
        ]
      : []),
    ...(payment.couponId
      ? [
          prisma.coupon.update({
            where: { id: payment.couponId },
            data: { usedCount: { increment: 1 } },
          }),
          prisma.couponUsage.create({
            data: {
              couponId: payment.couponId,
              userId: payment.userId,
              paymentId: payment.id,
            },
          }),
        ]
      : []),
  ]);

  const updated = await prisma.payment.findUnique({ where: { id: paymentId } });
  return { payment: updated, message: 'Manual payment approved — subscription activated' };
}

export async function rejectManualPayment(paymentId: string, reason?: string) {
  const payment = await prisma.payment.findUnique({
    where: { id: paymentId },
    include: { subscription: true },
  });
  if (!payment) throw new AppError('Payment not found', 404);
  if (payment.gateway !== 'MANUAL') throw new AppError('This is not a manual payment', 400);
  if (payment.status !== 'PENDING') throw new AppError('Payment is not pending', 400);

  const metadata = (payment.metadata as any) || {};

  await prisma.$transaction([
    prisma.payment.update({
      where: { id: paymentId },
      data: {
        status: 'FAILED',
        metadata: {
          ...metadata,
          rejectedAt: new Date().toISOString(),
          rejectionReason: reason || 'Manual payment rejected',
        },
      },
    }),
    ...(payment.subscription
      ? [
          prisma.subscription.update({
            where: { id: payment.subscription.id },
            data: { status: 'CANCELLED' },
          }),
        ]
      : []),
  ]);

  const updated = await prisma.payment.findUnique({ where: { id: paymentId } });
  return { payment: updated, message: 'Manual payment rejected' };
}
