import axios, { AxiosInstance } from 'axios';
import crypto from 'crypto';
import { chechepayConfig } from '../../config/payment';
import { env } from '../../config/environment';
import { AppError } from '../../middleware/errorHandler';
import logger from '../../utils/logger';

/**
 * ChechePay merchant gateway client.
 *
 * Official docs: https://merchant.chechepay.com/docs
 *  - Base URL: CHECHEPAY_BASE_URL (default https://merchant.chechepay.com/finance/api/v1)
 *  - Auth: X-API-Key (test keys are pk_test_…, live keys pk_live_…)
 *  - Initialize: POST /transactions/initialize
 *  - Server-to-server verify: GET /transactions/merchant-verify/:tx_ref
 *  - Webhook signature: X-Cheche-Signature = HMAC-SHA256(raw body, signing secret)
 */

export const CHECHEPAY_PROVIDER = 'CHECHEPAY';

export interface ChechepayInitializeResult {
  transactionId: string;
  txRef: string;
  checkoutUrl: string;
  currency: string;
  quotedAmount: string;
  totalAmount: string;
  baseAmount: string;
  feeAmount: string;
  feeInclusionType: string | null;
  expiresAt: Date | null;
}

export interface ChechepayVerification {
  transactionId: string | null;
  txRef: string | null;
  status: string;
  amount: string | null;
  currency: string | null;
  paymentType: string | null;
  isFinal: boolean;
  raw: Record<string, unknown>;
}

export interface ChechepayWebhookPayload {
  event?: string;
  created_at?: string;
  data?: {
    transaction_id?: string;
    tx_ref?: string;
    amount?: string | number;
    currency?: string;
    status?: string;
  };
}

export function isChechepayConfigured(): boolean {
  return Boolean(chechepayConfig.apiKey);
}

export function isChechepayWebhookConfigured(): boolean {
  return Boolean(chechepayConfig.webhookSecret);
}

function getClient(): AxiosInstance {
  if (!chechepayConfig.apiKey) {
    throw new AppError('ChechePay is not configured on this server', 503);
  }
  return axios.create({
    baseURL: chechepayConfig.baseUrl,
    timeout: chechepayConfig.timeoutMs,
    headers: {
      'X-API-Key': chechepayConfig.apiKey,
      'Content-Type': 'application/json',
      Accept: 'application/json',
    },
  });
}

/** Amounts are decimal strings in ChechePay; never send floats. */
export function toAmountString(amount: number): string {
  return amount.toFixed(2);
}

/** Unique merchant reference for a payment attempt. */
export function generateTxRef(paymentId: string): string {
  return `nk-${paymentId}-${crypto.randomBytes(4).toString('hex')}`;
}

function asString(value: unknown): string {
  return value === null || value === undefined ? '' : String(value);
}

function asDate(value: unknown): Date | null {
  if (!value || typeof value !== 'string') return null;
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

/**
 * ChechePay rejects callback/return URLs that are not public HTTPS origins
 * (APISIX answers 403 for localhost/private/http URLs). When APP_URL is a
 * local development origin we simply omit them; the hosted checkout still
 * works and the webhook configured in the dashboard remains the source of
 * truth.
 */
function publicHttpsOrigin(): string | null {
  const raw = (env.APP_URL || '').trim().replace(/\/+$/, '');
  if (!raw) return null;
  try {
    const url = new URL(raw);
    if (url.protocol !== 'https:') return null;
    const host = url.hostname.toLowerCase();
    if (
      host === 'localhost' ||
      host === '127.0.0.1' ||
      host === '0.0.0.0' ||
      host === '::1' ||
      host.endsWith('.local') ||
      /^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)/.test(host)
    ) {
      return null;
    }
    return raw;
  } catch {
    return null;
  }
}

function providerFailure(operation: string, error: unknown): never {
  if (axios.isAxiosError(error)) {
    const status = error.response?.status ?? 'network';
    const responseData = error.response?.data as Record<string, unknown> | undefined;
    const message = asString(responseData?.message || responseData?.error || responseData?.error_description);
    const code = asString(responseData?.code);

    // Structured diagnostic logging (never log API keys or raw bodies)
    logger.error(
      `[ChechePay] ${operation} failed: status=${status} message=${message || 'none'} code=${code || 'none'}`
    );

    if (status === 401 || status === 403) {
      throw new AppError(
        message ? `ChechePay authentication failed: ${message}` : 'ChechePay rejected the merchant credentials',
        503
      );
    }
    if (status === 400 || status === 422) {
      throw new AppError(
        message ? `ChechePay validation failed: ${message}` : 'Invalid payment request parameters for ChechePay',
        400
      );
    }
    if (status === 404) {
      throw new AppError(
        message || 'Transaction not found on ChechePay',
        404
      );
    }
    throw new AppError(
      message ? `ChechePay error: ${message}` : 'ChechePay is temporarily unavailable. Please try again.',
      502
    );
  }
  logger.error(`[ChechePay] ${operation} failed: ${(error as Error)?.message || 'unknown error'}`);
  throw new AppError('ChechePay is temporarily unavailable. Please try again.', 502);
}

export async function initializeTransaction(input: {
  paymentId: string;
  txRef: string;
  amount: number;
  currency: string;
  phoneNumber?: string | null;
  payerName?: string | null;
  payerEmail?: string | null;
}): Promise<ChechepayInitializeResult> {
  const client = getClient();
  const origin = publicHttpsOrigin();
  if (!origin) {
    logger.warn(
      'ChechePay: APP_URL is not a public HTTPS origin; sending initialize without callback_url/return_url'
    );
  }

  let response;
  try {
    response = await client.post('/transactions/initialize', {
      amount: toAmountString(input.amount),
      currency: input.currency,
      tx_ref: input.txRef,
      ...(input.phoneNumber ? { phone_number: input.phoneNumber } : {}),
      ...(input.payerName ? { payer_name: input.payerName } : {}),
      ...(input.payerEmail ? { payer_email: input.payerEmail } : {}),
      ...(origin
        ? {
            callback_url: `${origin}/api/v1/payments/webhooks/chechepay`,
            return_url: `${origin}/api/v1/payments/chechepay/return?tx_ref=${encodeURIComponent(
              input.txRef
            )}`,
          }
        : {}),
    });
  } catch (error) {
    providerFailure('initialize', error);
  }

  const data = (response?.data ?? {}) as Record<string, unknown>;
  const transactionId = asString(data.transaction_id);
  const checkoutUrl = asString(data.checkout_url);

  if (!transactionId || !checkoutUrl) {
    logger.error('ChechePay initialize returned an incomplete response');
    throw new AppError('ChechePay returned an invalid checkout response', 502);
  }

  return {
    transactionId,
    txRef: asString(data.tx_ref) || input.txRef,
    checkoutUrl,
    currency: (asString(data.currency) || input.currency).toUpperCase(),
    quotedAmount: asString(data.quoted_amount) || toAmountString(input.amount),
    totalAmount: asString(data.total_amount) || asString(data.amount) || toAmountString(input.amount),
    baseAmount: asString(data.base_amount) || toAmountString(input.amount),
    feeAmount: asString(data.fee_amount) || '0.00',
    feeInclusionType: data.fee_inclusion_type ? asString(data.fee_inclusion_type) : null,
    expiresAt: asDate(data.expires_at),
  };
}

/**
 * Server-to-server verification. Uses the merchant-scoped endpoint the docs
 * recommend after checkout, falling back to the general verify endpoint.
 */
export async function verifyTransaction(txRef: string): Promise<ChechepayVerification> {
  const client = getClient();
  const encoded = encodeURIComponent(txRef);

  let data: Record<string, unknown> = {};
  try {
    const response = await client.get(`/transactions/merchant-verify/${encoded}?refresh=1`);
    data = (response.data ?? {}) as Record<string, unknown>;
  } catch (error) {
    if (axios.isAxiosError(error) && error.response?.status === 404) {
      try {
        const fallback = await client.get(`/transactions/verify/${encoded}?refresh=1`);
        data = (fallback.data ?? {}) as Record<string, unknown>;
      } catch (fallbackError) {
        providerFailure('verify', fallbackError);
      }
    } else {
      providerFailure('verify', error);
    }
  }

  const status = asString(data?.status).toUpperCase() || 'PENDING';
  const isFinal =
    typeof data?.is_final === 'boolean'
      ? (data.is_final as boolean)
      : ['SUCCEEDED', 'FAILED', 'DECLINED', 'CANCELLED', 'CANCELED', 'EXPIRED'].includes(status);

  return {
    transactionId: asString(data?.transaction_id) || null,
    txRef: asString(data?.tx_ref) || txRef,
    status,
    amount: data?.amount !== undefined && data?.amount !== null ? asString(data.amount) : null,
    currency: data?.currency ? asString(data.currency).toUpperCase() : null,
    paymentType: data?.payment_type ? asString(data.payment_type) : null,
    isFinal,
    raw: data ?? {},
  };
}

/** HMAC-SHA256 (hex) of the exact raw request body, per the docs. */
export function computeWebhookSignature(rawBody: Buffer): string {
  return crypto
    .createHmac('sha256', chechepayConfig.webhookSecret)
    .update(rawBody)
    .digest('hex');
}

export function verifyWebhookSignature(rawBody: Buffer, signature?: string): boolean {
  if (!chechepayConfig.webhookSecret) return false;
  if (!signature) return false;

  const expected = Buffer.from(computeWebhookSignature(rawBody), 'utf8');
  const provided = Buffer.from(signature.trim().toLowerCase(), 'utf8');
  if (expected.length !== provided.length) return false;
  return crypto.timingSafeEqual(expected, provided);
}

/** True when `verified` equals one of the amounts we recorded at initialize. */
export function amountMatches(
  verifiedAmount: string | null,
  expected: Array<string | null | undefined>
): boolean {
  if (!verifiedAmount) return false;
  const normalized = Number(verifiedAmount);
  if (!Number.isFinite(normalized)) return false;
  return expected.some((value) => {
    if (value === null || value === undefined || value === '') return false;
    const candidate = Number(value);
    return Number.isFinite(candidate) && Math.abs(candidate - normalized) < 0.005;
  });
}
