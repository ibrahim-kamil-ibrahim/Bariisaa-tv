import dotenv from 'dotenv';
import { z } from 'zod';

dotenv.config();

const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'production', 'test']).default('development'),
  PORT: z.coerce.number().default(3000),
  API_PREFIX: z.string().default('/api/v1'),
  DATABASE_URL: z.string(),
  JWT_ACCESS_SECRET: z.string().min(32),
  JWT_REFRESH_SECRET: z.string().min(32),
  JWT_ACCESS_EXPIRES_IN: z.string().default('15m'),
  JWT_REFRESH_EXPIRES_IN: z.string().default('30d'),
  CORS_ORIGIN: z.string().default('*'),
  S3_ENDPOINT: z.string(),
  S3_REGION: z.string(),
  S3_BUCKET: z.string(),
  S3_ACCESS_KEY_ID: z.string(),
  S3_SECRET_ACCESS_KEY: z.string(),
  S3_SIGNED_URL_EXPIRY: z.coerce.number().default(3600),
  R2_ACCOUNT_ID: z.string().optional(),
  R2_ACCESS_KEY_ID: z.string().optional(),
  R2_SECRET_ACCESS_KEY: z.string().optional(),
  R2_BUCKET_NAME: z.string().optional(),
  R2_ENDPOINT: z.string().optional(),
  R2_PUBLIC_URL: z.string().optional(),
  FIREBASE_PROJECT_ID: z.string().optional(),
  FIREBASE_CLIENT_EMAIL: z.string().optional(),
  FIREBASE_PRIVATE_KEY: z.string().optional(),
  SMTP_HOST: z.string().default('smtp.sendgrid.net'),
  SMTP_PORT: z.coerce.number().default(587),
  SMTP_USER: z.string().default('apikey'),
  SMTP_PASS: z.string().optional(),
  SMTP_FROM: z.string().default('noreply@naik.com'),
  APP_URL: z.string().default('http://localhost:3000'),
  TWILIO_ACCOUNT_SID: z.string().optional(),
  TWILIO_AUTH_TOKEN: z.string().optional(),
  TWILIO_PHONE_NUMBER: z.string().optional(),
  STRIPE_SECRET_KEY: z.string().optional(),
  STRIPE_WEBHOOK_SECRET: z.string().optional(),
  // ChechePay merchant gateway — https://merchant.chechepay.com/docs
  // Server-side only. Never ship these values to the mobile app.
  CHECHEPAY_API_KEY: z.string().optional(),
  CHECHEPAY_BASE_URL: z.string().default('https://merchant.chechepay.com/finance/api/v1'),
  CHECHEPAY_WEBHOOK_SECRET: z.string().optional(),
  CHECHEPAY_CURRENCY: z.string().default('ETB'),
  CHECHEPAY_TIMEOUT_MS: z.coerce.number().default(20000),
  RATE_LIMIT_WINDOW_MS: z.coerce.number().default(60000),
  RATE_LIMIT_MAX_REQUESTS: z.coerce.number().default(100),
  AUTH_RATE_LIMIT_MAX: z.coerce.number().default(5),
  MAX_LOGIN_ATTEMPTS: z.coerce.number().default(5),
  LOGIN_LOCKOUT_MINUTES: z.coerce.number().default(15),
  AT_API_KEY: z.string().optional(),
  AT_USERNAME: z.string().default('sandbox'),
  AT_FROM: z.string().optional(),
  // ── GeezSMS (Ethiopian SMS gateway) ──────────────────────────────────
  // SMS_ENABLED must be exactly "true" before any message is sent.
  SMS_ENABLED: z.string().default('false'),
  SMS_PROVIDER: z.string().default('geezsms'),
  GEEZSMS_TOKEN: z.string().optional(),
  GEEZSMS_SENDER: z.string().optional(),
  GEEZSMS_SHORTCODE_ID: z.string().optional(),
  GEEZSMS_TIMEOUT_MS: z.coerce.number().default(20000),
  ENCRYPTION_KEY: z.string().min(32),
  ENCRYPTION_IV_LENGTH: z.coerce.number().default(16),
  GOOGLE_CLIENT_IDS: z.string().optional(),
  // Parent identity verification / Fayda (eSignet) National ID
  FAYDA_ISSUER: z.string().optional(),
  FAYDA_AUTHORIZATION_ENDPOINT: z.string().optional(),
  FAYDA_TOKEN_ENDPOINT: z.string().optional(),
  FAYDA_JWKS_URI: z.string().optional(),
  FAYDA_CLIENT_ID: z.string().optional(),
  FAYDA_CLIENT_SECRET: z.string().optional(),
  FAYDA_PRIVATE_KEY: z.string().optional(),
  FAYDA_PRIVATE_KEY_ALG: z.string().default('RS256'),
  FAYDA_KEY_ID: z.string().optional(),
  FAYDA_REDIRECT_URI: z.string().default('bariisaatv://fayda-callback'),
  FAYDA_SCOPE: z.string().default('openid profile'),
  FAYDA_TIMEOUT_MS: z.coerce.number().default(15000),
  PARENT_ID_SUBJECT_PEPPER: z.string().optional(),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  console.error('Invalid environment variables:', parsed.error.flatten().fieldErrors);
  process.exit(1);
}

export const env = parsed.data;
