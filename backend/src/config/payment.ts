import { env } from './environment';

export const stripeConfig = {
  secretKey: env.STRIPE_SECRET_KEY || '',
  webhookSecret: env.STRIPE_WEBHOOK_SECRET || '',
};

export const chechepayConfig = {
  apiKey: (env.CHECHEPAY_API_KEY || '').trim(),
  baseUrl: (env.CHECHEPAY_BASE_URL || 'https://merchant.chechepay.com/finance/api/v1').replace(/\/+$/, '').trim(),
  webhookSecret: (env.CHECHEPAY_WEBHOOK_SECRET || '').trim(),
  currency: (env.CHECHEPAY_CURRENCY || 'ETB').trim().toUpperCase(),
  timeoutMs: env.CHECHEPAY_TIMEOUT_MS,
};
