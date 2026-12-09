import { z } from 'zod';

export const sendTestSmsSchema = z.object({
  phone: z.string().min(7).max(20),
  message: z.string().min(1).max(320).optional(),
});
