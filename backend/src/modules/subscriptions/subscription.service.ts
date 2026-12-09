import prisma from '../../config/database';
import { AppError } from '../../middleware/errorHandler';
import { sendPushToDevices } from '../../utils/push';
import { sendSubscriptionReminder } from '../../utils/email';
import { sendSubscriptionReminderSms } from '../../utils/sms';
import logger from '../../utils/logger';
import { stripeConfig, chechepayConfig } from '../../config/payment';
import { env } from '../../config/environment';
import {
  generateTxRef,
  initializeTransaction as initializeChechepay,
  isChechepayConfigured,
} from '../payments/chechepay.service';
import Stripe from 'stripe';

export async function getPlans() {
  return prisma.subscriptionPlan.findMany({
    where: { isActive: true },
    orderBy: { price: 'asc' },
  });
}

export async function getPlansAll() {
  return prisma.subscriptionPlan.findMany({
    orderBy: { price: 'asc' },
  });
}

export async function getPlanById(id: string) {
  const plan = await prisma.subscriptionPlan.findUnique({
    where: { id },
  });

  if (!plan) {
    throw new AppError('Subscription plan not found', 404);
  }

  return plan;
}

export async function createPlan(data: {
  name: string;
  durationMonths: number;
  price: number;
  currency?: string;
  features?: any;
  isActive?: boolean;
}) {
  return prisma.subscriptionPlan.create({
    data: {
      name: data.name,
      durationMonths: data.durationMonths,
      price: data.price,
      currency: data.currency || 'USD',
      features: data.features,
      isActive: data.isActive ?? true,
    },
  });
}

export async function updatePlan(
  id: string,
  data: {
    name?: string;
    durationMonths?: number;
    price?: number;
    currency?: string;
    features?: any;
    isActive?: boolean;
  }
) {
  const plan = await prisma.subscriptionPlan.findUnique({
    where: { id },
  });

  if (!plan) {
    throw new AppError('Subscription plan not found', 404);
  }

  return prisma.subscriptionPlan.update({
    where: { id },
    data,
  });
}

export async function deletePlan(id: string) {
  const plan = await prisma.subscriptionPlan.findUnique({
    where: { id },
    include: { subscriptions: { where: { status: 'ACTIVE' } } },
  });

  if (!plan) {
    throw new AppError('Subscription plan not found', 404);
  }

  if (plan.subscriptions.length > 0) {
    throw new AppError('Cannot delete plan with active subscriptions. Deactivate it instead.', 400);
  }

  return prisma.subscriptionPlan.delete({ where: { id } });
}

export async function getManualPaymentInstructions(channel: 'BANK' | 'MOBILE_MONEY') {
  // Read configured accounts from AppSetting; fall back to sensible defaults.
  const setting = await prisma.appSetting
    .findUnique({ where: { key: 'manual_payment_accounts' } })
    .catch(() => null);
  const configured = (setting?.value as any) || {};

  if (channel === 'BANK') {
    return {
      type: 'BANK' as const,
      bankName: configured.bankName || 'CBE Bank',
      accountNumber: configured.bankAccountNumber || '1000123456789',
      accountName: configured.bankAccountName || 'Bariisaa TV PLC',
      swiftCode: configured.swiftCode || 'CBETAA',
    };
  }
  return {
    type: 'MOBILE_MONEY' as const,
    provider: configured.mobileProvider || 'Mobile Money',
    phoneNumber: configured.mobileNumber || '0911000000',
    accountName: configured.mobileAccountName || 'Bariisaa TV PLC',
  };
}

export async function subscribe(
  userId: string,
  planId: string,
  couponCode: string | undefined,
  gateway: 'CHECHEPAY' | 'STRIPE' | 'MANUAL',
  manualOptions?: { channel?: 'BANK' | 'MOBILE_MONEY'; accountName?: string; reference?: string }
) {
  const plan = await prisma.subscriptionPlan.findUnique({
    where: { id: planId },
  });

  if (!plan || !plan.isActive) {
    throw new AppError('Subscription plan not found or inactive', 404);
  }

  let finalAmount = plan.price;
  let couponId: string | null = null;

  if (couponCode) {
    const coupon = await prisma.coupon.findUnique({
      where: { code: couponCode },
    });

    if (!coupon) {
      throw new AppError('Invalid coupon code', 400);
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

    if (coupon.discountType === 'PERCENTAGE') {
      finalAmount = plan.price * (1 - coupon.discountValue / 100);
    } else {
      finalAmount = Math.max(0, plan.price - coupon.discountValue);
    }

    couponId = coupon.id;
  }

  if (gateway === 'CHECHEPAY') {
    if (!isChechepayConfigured()) {
      throw new AppError('ChechePay is not available right now. Please use another method.', 503);
    }
    // ChechePay settles in ETB; never convert silently or invent a rate.
    if (plan.currency.toUpperCase() !== chechepayConfig.currency) {
      throw new AppError(
        `ChechePay charges in ${chechepayConfig.currency}, but this plan is priced in ${plan.currency}.`,
        400
      );
    }
    if (finalAmount <= 0) {
      throw new AppError('This plan is not payable with ChechePay.', 400);
    }
  }

  const payment = await prisma.payment.create({
    data: {
      userId,
      amount: finalAmount,
      currency: plan.currency,
      gateway,
      status: 'PENDING',
      couponId,
    },
  });

  let paymentUrl: string | null = null;
  let checkoutInfo: any = null;

  if (gateway === 'STRIPE') {
    const stripe = new Stripe(stripeConfig.secretKey, {
      apiVersion: '2025-02-24.acacia',
    });

    const session = await stripe.checkout.sessions.create({
      payment_method_types: ['card'],
      line_items: [
        {
          price_data: {
            currency: plan.currency.toLowerCase(),
            product_data: {
              name: plan.name,
              description: `${plan.durationMonths} months subscription`,
            },
            unit_amount: Math.round(finalAmount * 100),
          },
          quantity: 1,
        },
      ],
      mode: 'payment',
      success_url: `${env.APP_URL}/payment/success?session_id={CHECKOUT_SESSION_ID}`,
      cancel_url: `${env.APP_URL}/payment/cancel`,
      metadata: {
        paymentId: payment.id,
        userId,
        planId,
      },
    });

    paymentUrl = session.url;
    checkoutInfo = { sessionId: session.id };

    await prisma.payment.update({
      where: { id: payment.id },
      data: { gatewayTransactionId: session.id },
    });
  } else if (gateway === 'CHECHEPAY') {
    // Hosted checkout: the backend creates the transaction and returns the
    // signed checkout_url. The browser redirect alone never activates access;
    // activation happens only in the signed webhook / verified status flow.
    const txRef = generateTxRef(payment.id);
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { name: true, email: true, phone: true },
    });

    try {
      const checkout = await initializeChechepay({
        paymentId: payment.id,
        txRef,
        amount: finalAmount,
        currency: plan.currency.toUpperCase(),
        phoneNumber: user?.phone,
        payerName: user?.name,
        payerEmail: user?.email,
      });

      paymentUrl = checkout.checkoutUrl;
      checkoutInfo = {
        provider: 'CHECHEPAY',
        mode: 'hosted',
        txRef: checkout.txRef,
        transactionId: checkout.transactionId,
        quotedAmount: checkout.quotedAmount,
        totalAmount: checkout.totalAmount,
        feeAmount: checkout.feeAmount,
        currency: checkout.currency,
        expiresAt: checkout.expiresAt ? checkout.expiresAt.toISOString() : null,
      };

      await prisma.payment.update({
        where: { id: payment.id },
        data: {
          gatewayTransactionId: checkout.transactionId,
          txRef: checkout.txRef,
          checkoutUrl: checkout.checkoutUrl,
          providerStatus: 'PENDING',
          expiresAt: checkout.expiresAt,
          metadata: {
            provider: 'CHECHEPAY',
            userId,
            planId,
            txRef: checkout.txRef,
            transactionId: checkout.transactionId,
            quotedAmount: checkout.quotedAmount,
            totalAmount: checkout.totalAmount,
            baseAmount: checkout.baseAmount,
            feeAmount: checkout.feeAmount,
            feeInclusionType: checkout.feeInclusionType,
            currency: checkout.currency,
          },
        },
      });

      await prisma.transactionLog.create({
        data: {
          paymentId: payment.id,
          userId,
          gateway: 'CHECHEPAY',
          eventType: 'payment.initialized',
          amount: finalAmount,
          currency: plan.currency,
          gatewayTxId: checkout.transactionId,
          status: 'SUCCESS',
        },
      });
    } catch (error) {
      await prisma.payment.update({
        where: { id: payment.id },
        data: {
          status: 'FAILED',
          txRef,
          failureReason: ((error as Error)?.message || 'ChechePay initialization failed').slice(0, 240),
        },
      });
      await prisma.transactionLog.create({
        data: {
          paymentId: payment.id,
          userId,
          gateway: 'CHECHEPAY',
          eventType: 'payment.initialize_failed',
          amount: finalAmount,
          currency: plan.currency,
          status: 'FAILED',
        },
      });
      throw error;
    }
  } else if (gateway === 'MANUAL') {
    // Manual payment (bank transfer / mobile money): store user's reference,
    // return account instructions, and leave payment PENDING until an admin approves.
    const channel = manualOptions?.channel || 'BANK';
    const instructions = await getManualPaymentInstructions(channel);

    await prisma.payment.update({
      where: { id: payment.id },
      data: {
        metadata: {
          channel,
          accountName: manualOptions?.accountName || null,
          reference: manualOptions?.reference || null,
          submittedAt: new Date().toISOString(),
        },
      },
    });

    checkoutInfo = {
      channel,
      instructions,
      requiresApproval: true,
      submittedReference: manualOptions?.reference || null,
    };
  }

  const startDate = new Date();
  const endDate = new Date();
  endDate.setMonth(endDate.getMonth() + plan.durationMonths);

  const subscription = await prisma.subscription.create({
    data: {
      userId,
      planId,
      startDate,
      endDate,
      status: 'PENDING' as any,
      paymentId: payment.id,
    },
  });

  return {
    paymentId: payment.id,
    subscriptionId: subscription.id,
    amount: finalAmount,
    currency: plan.currency,
    gateway,
    paymentUrl,
    checkoutInfo,
  };
}

export async function getUserSubscription(userId: string) {
  const subscription = await prisma.subscription.findFirst({
    where: {
      userId,
      status: 'ACTIVE',
      endDate: { gte: new Date() },
    },
    include: {
      plan: true,
    },
    orderBy: { endDate: 'desc' },
  });

  return subscription;
}

export async function getSubscriptionHistory(userId: string) {
  return prisma.subscription.findMany({
    where: { userId },
    include: {
      plan: true,
      payment: {
        select: {
          amount: true,
          currency: true,
          gateway: true,
          status: true,
          createdAt: true,
        },
      },
    },
    orderBy: { createdAt: 'desc' },
  });
}

export async function checkSubscriptionActive(userId: string): Promise<boolean> {
  const subscription = await prisma.subscription.findFirst({
    where: {
      userId,
      status: 'ACTIVE',
      endDate: { gte: new Date() },
    },
  });

  return !!subscription;
}

export async function cancelSubscription(userId: string) {
  const subscription = await prisma.subscription.findFirst({
    where: { userId, status: 'ACTIVE', endDate: { gte: new Date() } },
  });
  if (!subscription) {
    throw new AppError('Active subscription not found', 404);
  }
  return prisma.subscription.update({
    where: { id: subscription.id },
    data: { status: 'CANCELLED' as any },
  });
}

export async function renewSubscriptionReminder() {
  const now = new Date();
  const reminderDays = [7, 3, 1];

  for (const days of reminderDays) {
    const targetDate = new Date(now);
    targetDate.setDate(targetDate.getDate() + days);
    const startOfDay = new Date(targetDate);
    startOfDay.setHours(0, 0, 0, 0);
    const endOfDay = new Date(targetDate);
    endOfDay.setHours(23, 59, 59, 999);

    const subscriptions = await prisma.subscription.findMany({
      where: {
        status: 'ACTIVE',
        endDate: {
          gte: startOfDay,
          lte: endOfDay,
        },
      },
      include: {
        user: {
          select: {
            id: true,
            email: true,
            name: true,
            phone: true,
            phoneVerified: true,
            fcmToken: true,
          },
        },
        plan: {
          select: {
            name: true,
          },
        },
      },
    });

    for (const subscription of subscriptions) {
      const { user, plan } = subscription;

      if (user.fcmToken) {
        await sendPushToDevices([user.fcmToken], {
          title: 'Subscription Expiring Soon',
          body: `Your ${plan.name} subscription expires in ${days} day(s). Renew now!`,
          data: {
            type: 'subscription_reminder',
            subscriptionId: subscription.id,
            daysLeft: days.toString(),
          },
        });
      }

      if (user.email) {
        await sendSubscriptionReminder(user.email, plan.name, days);
      }

      if (user.phone && user.phoneVerified) {
        try {
          await sendSubscriptionReminderSms(user.phone, plan.name, days);
        } catch (error) {
          // A failed reminder SMS must never abort the reminder run.
          const detail = error instanceof Error ? error.message : String(error);
          logger.warn(
            `[SMS] Subscription reminder failed for user ${user.id}: ${detail}`
          );
        }
      }
    }
  }
}
