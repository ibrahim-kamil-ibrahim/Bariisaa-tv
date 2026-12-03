import { z } from 'zod';

export const setPinSchema = z.object({
  pin: z
    .string()
    .regex(/^\d{4,6}$/, 'PIN must be 4 to 6 digits'),
  verificationToken: z.string().min(20, 'Verification token is required'),
});

export const verifyPinSchema = z.object({
  pin: z
    .string()
    .regex(/^\d{4,6}$/, 'PIN must be 4 to 6 digits'),
});

export const verifyCodeSchema = z.object({
  channel: z.enum(['email', 'sms']),
  code: z.string().regex(/^\d{6}$/, 'Enter the 6-digit code'),
});

export const nationalIdCallbackSchema = z.object({
  code: z.string().min(1, 'Authorization code is required'),
  state: z.string().min(1, 'State is required'),
});
