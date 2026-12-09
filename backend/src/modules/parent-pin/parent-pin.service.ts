import crypto from 'crypto';
import bcrypt from 'bcrypt';
import { Prisma } from '@prisma/client';
import prisma from '../../config/database';
import { env } from '../../config/environment';
import { AppError } from '../../middleware/errorHandler';
import { createOtp, verifyOtp } from '../../utils/otp';
import { sendOtpEmail } from '../../utils/email';
import { isSmsConfigured, sendOtpSms } from '../../utils/sms';

export type ParentVerificationMethod = 'email' | 'sms' | 'national_id';
export type CodeChannel = 'email' | 'sms';

const VERIFICATION_TTL_MS = 10 * 60 * 1000;
const CODE_TTL_MINUTES = 10;
const MAX_FAILED_NATIONAL_ID_ATTEMPTS_PER_HOUR = 5;
const PIN_PATTERN = /^\d{4,6}$/;
const BCRYPT_ROUNDS = 12;

export function hashVerificationToken(raw: string): string {
  return crypto.createHash('sha256').update(raw).digest('hex');
}

/**
 * The only thing we keep from a Fayda subject ("sub") claim is an HMAC.
 * A pepper in the environment makes the hash useless if the DB leaks.
 */
export function hashSubjectIdentifier(subject: string): string {
  const pepper = env.PARENT_ID_SUBJECT_PEPPER ?? env.ENCRYPTION_KEY;
  return crypto.createHmac('sha256', pepper).update(subject).digest('hex');
}

export function maskEmail(email: string): string {
  const [name, domain] = email.split('@');
  if (!domain) return '***';
  const visible = name.slice(0, 2);
  return `${visible}${'*'.repeat(Math.max(2, name.length - 2))}@${domain}`;
}

export function maskPhone(phone: string): string {
  const digits = phone.replace(/\s+/g, '');
  if (digits.length <= 4) return '****';
  return `${'*'.repeat(digits.length - 4)}${digits.slice(-4)}`;
}

export async function logSecurityEvent(
  userId: string,
  action: string,
  details?: Record<string, unknown>
): Promise<void> {
  try {
    await prisma.auditLog.create({
      data: {
        userId,
        action,
        resource: 'parent_identity',
        details: details ? (details as Prisma.InputJsonValue) : undefined,
      },
    });
  } catch {
    // Security logging must never break the user flow.
  }
}

export async function assertNotThrottled(userId: string): Promise<void> {
  const failed = await prisma.auditLog.count({
    where: {
      userId,
      action: 'PARENT_NATIONAL_ID_FAILED',
      createdAt: { gte: new Date(Date.now() - 60 * 60 * 1000) },
    },
  });

  if (failed >= MAX_FAILED_NATIONAL_ID_ATTEMPTS_PER_HOUR) {
    throw new AppError(
      'Too many ID attempts. Try again later or use an email/SMS code instead.',
      429
    );
  }
}

export interface IssuedVerification {
  verificationToken: string;
  expiresAt: Date;
  method: ParentVerificationMethod;
}

export async function issueVerificationToken(
  userId: string,
  method: ParentVerificationMethod
): Promise<IssuedVerification> {
  const raw = crypto.randomBytes(32).toString('base64url');
  const expiresAt = new Date(Date.now() + VERIFICATION_TTL_MS);

  await prisma.parentVerificationToken.create({
    data: {
      userId,
      tokenHash: hashVerificationToken(raw),
      method,
      expiresAt,
    },
  });

  return { verificationToken: raw, expiresAt, method };
}

export async function consumeVerificationToken(
  userId: string,
  rawToken: string,
  allowedMethods?: ParentVerificationMethod[]
): Promise<ParentVerificationMethod> {
  const record = await prisma.parentVerificationToken.findUnique({
    where: { tokenHash: hashVerificationToken(rawToken) },
  });

  if (
    !record ||
    record.userId !== userId ||
    record.usedAt ||
    record.expiresAt <= new Date()
  ) {
    throw new AppError(
      'Verification expired. Verify your identity again.',
      400
    );
  }

  if (allowedMethods && !allowedMethods.includes(record.method as ParentVerificationMethod)) {
    throw new AppError('This verification method cannot be used for a PIN.', 400);
  }

  // Atomic single use: a concurrent request cannot consume the same token.
  const consumed = await prisma.parentVerificationToken.updateMany({
    where: { id: record.id, usedAt: null },
    data: { usedAt: new Date() },
  });
  if (consumed.count !== 1) {
    throw new AppError(
      'Verification expired. Verify your identity again.',
      400
    );
  }

  return record.method as ParentVerificationMethod;
}

export interface ParentPinStatus {
  pinSet: boolean;
  nationalIdLinked: boolean;
  nationalIdLinkedAt: Date | null;
  methods: {
    email: boolean;
    sms: boolean;
    nationalId: boolean;
  };
  providers: {
    email: boolean;
    sms: boolean;
    nationalId: boolean;
  };
}

export async function getStatus(userId: string): Promise<ParentPinStatus> {
  const [pin, link, user] = await Promise.all([
    prisma.parentPin.findUnique({ where: { userId } }),
    prisma.parentIdentityLink.findUnique({ where: { userId } }),
    prisma.user.findUnique({
      where: { id: userId },
      select: { email: true, phone: true, emailVerified: true, phoneVerified: true },
    }),
  ]);

  const emailConfigured = Boolean(env.SMTP_PASS);
  const smsConfigured = isSmsConfigured();
  const nationalIdConfigured = Boolean(
    env.FAYDA_ISSUER &&
      env.FAYDA_AUTHORIZATION_ENDPOINT &&
      env.FAYDA_TOKEN_ENDPOINT &&
      env.FAYDA_JWKS_URI &&
      env.FAYDA_CLIENT_ID
  );

  return {
    pinSet: Boolean(pin),
    nationalIdLinked: Boolean(link),
    nationalIdLinkedAt: link?.verifiedAt ?? null,
    methods: {
      email: Boolean(user?.email && user.emailVerified),
      sms: Boolean(user?.phone && user.phoneVerified),
      nationalId: nationalIdConfigured,
    },
    providers: {
      email: emailConfigured,
      sms: smsConfigured,
      nationalId: nationalIdConfigured,
    },
  };
}

export async function setPin(
  userId: string,
  pin: string,
  verificationToken: string,
  mode: 'set' | 'reset'
): Promise<void> {
  if (!PIN_PATTERN.test(pin)) {
    throw new AppError('PIN must be 4 to 6 digits.', 400);
  }

  await consumeVerificationToken(userId, verificationToken, [
    'email',
    'sms',
    'national_id',
  ]);

  const pinHash = await bcrypt.hash(pin, BCRYPT_ROUNDS);

  await prisma.parentPin.upsert({
    where: { userId },
    create: { userId, pinHash },
    update: { pinHash },
  });

  await logSecurityEvent(
    userId,
    mode === 'set' ? 'PARENT_PIN_SET' : 'PARENT_PIN_RESET'
  );
}

export async function verifyPin(userId: string, pin: string): Promise<boolean> {
  const row = await prisma.parentPin.findUnique({ where: { userId } });
  if (!row) return false;
  return bcrypt.compare(pin, row.pinHash);
}

export interface CodeSent {
  channel: CodeChannel;
  sentTo: string;
  expiresAt: Date;
}

export async function startCodeVerification(
  userId: string,
  channel: CodeChannel
): Promise<CodeSent> {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: {
      email: true,
      phone: true,
      emailVerified: true,
      phoneVerified: true,
    },
  });

  if (!user) throw new AppError('Account not found.', 404);

  const expiresAt = new Date(Date.now() + CODE_TTL_MINUTES * 60 * 1000);

  if (channel === 'email') {
    if (!env.SMTP_PASS) {
      throw new AppError(
        'Email codes are not configured yet. Use another verification method.',
        503
      );
    }
    if (!user.email || !user.emailVerified) {
      throw new AppError(
        'Add and verify an email address before using email codes.',
        400
      );
    }
    const code = await createOtp(userId, 'parent_pin_email', CODE_TTL_MINUTES);
    try {
      await sendOtpEmail(user.email, code);
    } catch {
      throw new AppError(
        'We could not send an email code. Try SMS or National ID instead.',
        503
      );
    }
    await logSecurityEvent(userId, 'PARENT_EMAIL_CODE_SENT');
    return { channel, sentTo: maskEmail(user.email), expiresAt };
  }

  if (!isSmsConfigured()) {
    throw new AppError(
      'SMS codes are not configured yet. Use another verification method.',
      503
    );
  }
  if (!user.phone || !user.phoneVerified) {
    throw new AppError(
      'Add and verify a phone number before using SMS codes.',
      400
    );
  }
  const code = await createOtp(userId, 'parent_pin_sms', CODE_TTL_MINUTES);
  try {
    await sendOtpSms(user.phone, code);
  } catch {
    throw new AppError(
      'We could not send an SMS code. Try email or National ID instead.',
      503
    );
  }
  await logSecurityEvent(userId, 'PARENT_SMS_CODE_SENT');
  return { channel, sentTo: maskPhone(user.phone), expiresAt };
}

export async function verifyCode(
  userId: string,
  channel: CodeChannel,
  code: string
): Promise<IssuedVerification> {
  const purpose = channel === 'email' ? 'parent_pin_email' : 'parent_pin_sms';
  const valid = await verifyOtp(userId, code, purpose);

  if (!valid) {
    await logSecurityEvent(userId, 'PARENT_CODE_FAILED', { channel });
    throw new AppError('That code is not valid. Try again.', 400);
  }

  const method: ParentVerificationMethod = channel;
  const issued = await issueVerificationToken(userId, method);
  await logSecurityEvent(
    userId,
    channel === 'email' ? 'PARENT_EMAIL_VERIFIED' : 'PARENT_SMS_VERIFIED'
  );
  return issued;
}
