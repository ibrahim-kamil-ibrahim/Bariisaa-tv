import { env } from '../config/environment';
import logger from './logger';

/**
 * GeezSMS adapter (https://api.geezsms.com/api/v1/sms/send).
 *
 * The provider only accepts GET requests with query parameters, a sender name
 * approved on the account, and a recipient in `2519XXXXXXXX` form. Messages
 * longer than one SMS are split into 153-character parts and sent in order.
 *
 * The API token is read from the environment and never logged or returned.
 */

const GEEZSMS_ENDPOINT = 'https://api.geezsms.com/api/v1/sms/send';
const SINGLE_SMS_MAX_CHARS = 160;
const MULTIPART_CHUNK_CHARS = 153;

export class SmsError extends Error {
  readonly userMessage: string;
  readonly statusCode: number;

  constructor(message: string, userMessage: string, statusCode = 502) {
    super(message);
    this.name = 'SmsError';
    this.userMessage = userMessage;
    this.statusCode = statusCode;
  }
}

export interface SmsSendResult {
  sent: boolean;
  skipped: boolean;
  provider: 'geezsms';
  /** Normalized `2519XXXXXXXX` recipient, or null when skipped. */
  phone: string | null;
  /** Number of SMS parts sent (or that would have been sent). */
  chunks: number;
  reason?: string;
  providerResponses: unknown[];
}

// Placeholder values from .env.example must never be treated as credentials.
const PLACEHOLDER = /^(your|changeme|change-me|replace|placeholder|xxx)/i;

function token(): string {
  return env.GEEZSMS_TOKEN?.trim() ?? '';
}

function sender(): string {
  return env.GEEZSMS_SENDER?.trim() ?? '';
}

export function isSmsEnabled(): boolean {
  return env.SMS_ENABLED === 'true';
}

/**
 * True when SMS is switched on and both the token and sender are present.
 * Callers use this for UI/status; sendSms() still re-checks safely.
 */
export function isSmsConfigured(): boolean {
  const current = token();
  return (
    isSmsEnabled() &&
    current.length > 0 &&
    !PLACEHOLDER.test(current) &&
    sender().length > 0
  );
}

function skipReason(): string | null {
  if (!isSmsEnabled()) return 'SMS_ENABLED is not true';
  if (!token()) return 'GEEZSMS_TOKEN is not configured';
  if (PLACEHOLDER.test(token())) return 'GEEZSMS_TOKEN is still a placeholder';
  if (!sender()) return 'GEEZSMS_SENDER is not configured';
  return null;
}

/** Strip the token from provider text before it reaches a log line. */
function redact(value: string): string {
  const current = token();
  return current ? value.split(current).join('[redacted]') : value;
}

function truncate(value: string, max = 300): string {
  return value.length > max ? `${value.slice(0, max)}…` : value;
}

const DUMMY_NATIONALS = new Set(['700000000', '900000000', '000000000']);

function isDummyNational(national: string): boolean {
  return (
    DUMMY_NATIONALS.has(national) ||
    /^(\d)\1{8}$/.test(national) || // 000000000, 999999999, …
    /0{7}$/.test(national) // 970000000, 700000000, …
  );
}

/**
 * Normalize to GeezSMS's required `2519XXXXXXXX` form.
 *
 * Accepts `0980030903`, `980030903`, `251980030903`, `+251980030903`, and
 * `00251980030903`. Returns null for malformed or dummy numbers.
 */
export function normalizeGeezPhone(raw: string): string | null {
  let value = String(raw ?? '').replace(/[^0-9+]/g, '');
  if (value.startsWith('+')) value = value.slice(1);
  if (value.startsWith('00')) value = value.slice(2);
  if (value.startsWith('0') && value.length >= 9 && value.length <= 10) {
    value = `251${value.slice(1)}`;
  } else if (/^[79]\d{8}$/.test(value)) {
    // Bare national number (980030903) → add the country code.
    value = `251${value}`;
  }
  if (!/^251\d{9}$/.test(value)) return null;

  const national = value.slice(3);
  if (isDummyNational(national)) return null;
  return value;
}

/** Split messages the way the gateway bills them: 153-char multipart parts. */
export function splitSmsMessage(message: string): string[] {
  if (message.length <= SINGLE_SMS_MAX_CHARS) return [message];
  const chunks: string[] = [];
  for (let i = 0; i < message.length; i += MULTIPART_CHUNK_CHARS) {
    chunks.push(message.slice(i, i + MULTIPART_CHUNK_CHARS));
  }
  return chunks;
}

interface ChunkResponse {
  status: number;
  data: unknown;
}

async function sendChunk(
  phone: string,
  message: string,
  chunkIndex: number,
  chunkCount: number
): Promise<ChunkResponse> {
  const params = new URLSearchParams({
    token: token(),
    phone,
    msg: message,
    sender: sender(),
  });
  const shortcode = env.GEEZSMS_SHORTCODE_ID?.trim();
  if (shortcode) params.set('shortcode_id', shortcode);

  const attemptedAt = new Date().toISOString();
  logger.info(
    `[SMS] geeszms attempt phone=${phone} chunk=${chunkIndex}/${chunkCount} ` +
      `chars=${message.length} sender=${sender()} at=${attemptedAt}`
  );

  let response: Response;
  try {
    response = await fetch(`${GEEZSMS_ENDPOINT}?${params.toString()}`, {
      method: 'GET',
      signal: AbortSignal.timeout(env.GEEZSMS_TIMEOUT_MS),
    });
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    logger.error(
      `[SMS] geeszms network error phone=${phone} chunk=${chunkIndex}/${chunkCount} ` +
        `at=${new Date().toISOString()} error=${redact(truncate(detail))}`
    );
    throw new SmsError(
      `GeezSMS request failed: ${detail}`,
      'We could not reach the SMS provider. Please try again in a moment.'
    );
  }

  const text = await response.text();
  let data: Record<string, unknown>;
  try {
    data = JSON.parse(text) as Record<string, unknown>;
  } catch {
    data = { raw: text };
  }

  const providerMessage = stringifyProviderMessage(data);
  const succeeded = response.ok && data.error === false;

  if (!succeeded) {
    logger.warn(
      `[SMS] geeszms failure phone=${phone} chunk=${chunkIndex}/${chunkCount} ` +
        `status=${response.status} at=${new Date().toISOString()} ` +
        `provider=${redact(truncate(providerMessage))}`
    );
    throw new SmsError(
      `GeezSMS failed (HTTP ${response.status}): ${providerMessage}`,
      'The SMS could not be delivered. Please try again in a moment.'
    );
  }

  logger.info(
    `[SMS] geeszms success phone=${phone} chunk=${chunkIndex}/${chunkCount} ` +
      `status=${response.status} at=${new Date().toISOString()} ` +
      `provider=${redact(truncate(providerMessage, 160))}`
  );
  return { status: response.status, data };
}

function stringifyProviderMessage(data: Record<string, unknown>): string {
  const message = data.msg ?? data.message;
  if (typeof message === 'string' && message.trim().length > 0) {
    return message;
  }
  try {
    return JSON.stringify(data);
  } catch {
    return String(data);
  }
}

/**
 * Reusable GeezSMS send function.
 *
 * - Returns `{ skipped: true }` (and logs why) when SMS is disabled or
 *   credentials are missing, so notification code never crashes.
 * - Throws [SmsError] for invalid recipients and provider failures.
 * - Sends multipart messages sequentially.
 */
export async function sendSms(
  phone: string,
  message: string
): Promise<SmsSendResult> {
  const reason = skipReason();
  if (reason) {
    logger.warn(
      `[SMS] skipped phone=${phone || '(empty)'} at=${new Date().toISOString()} reason=${reason}`
    );
    return {
      sent: false,
      skipped: true,
      provider: 'geezsms',
      phone: null,
      chunks: 0,
      reason,
      providerResponses: [],
    };
  }

  if (!message || message.trim().length === 0) {
    throw new SmsError(
      'Refusing to send an empty SMS',
      'The SMS message is empty.',
      400
    );
  }

  const normalized = normalizeGeezPhone(phone);
  if (!normalized) {
    logger.warn(
      `[SMS] invalid recipient phone=${phone || '(empty)'} at=${new Date().toISOString()}`
    );
    throw new SmsError(
      `Invalid or dummy Ethiopian phone number: ${phone}`,
      'That phone number is not valid for SMS delivery.',
      400
    );
  }

  const chunks = splitSmsMessage(message);
  const providerResponses: unknown[] = [];
  for (let i = 0; i < chunks.length; i += 1) {
    const result = await sendChunk(
      normalized,
      chunks[i],
      i + 1,
      chunks.length
    );
    providerResponses.push(result.data);
  }

  return {
    sent: true,
    skipped: false,
    provider: 'geezsms',
    phone: normalized,
    chunks: chunks.length,
    providerResponses,
  };
}

/**
 * OTP delivery. Skipped SMS is surfaced as a failure so the app never claims
 * "code sent" when the gateway is disabled or misconfigured.
 */
export async function sendOtpSms(phone: string, otp: string): Promise<void> {
  const result = await sendSms(
    phone,
    `Your Naik verification code is: ${otp}. Valid for 5 minutes.`
  );
  if (!result.sent) {
    throw new SmsError(
      `SMS skipped: ${result.reason ?? 'provider not configured'}`,
      'SMS delivery is not available right now. Please contact support.'
    );
  }
}

export async function sendPasswordResetSms(
  phone: string,
  otp: string
): Promise<void> {
  const result = await sendSms(
    phone,
    `Your Naik password reset code is: ${otp}. Valid for 15 minutes.`
  );
  if (!result.sent) {
    throw new SmsError(
      `SMS skipped: ${result.reason ?? 'provider not configured'}`,
      'SMS delivery is not available right now. Please contact support.'
    );
  }
}

export async function sendSubscriptionReminderSms(
  phone: string,
  planName: string,
  daysLeft: number
): Promise<void> {
  await sendSms(
    phone,
    `Your Naik ${planName} subscription expires in ${daysLeft} day(s). Renew now to keep listening.`
  );
}
