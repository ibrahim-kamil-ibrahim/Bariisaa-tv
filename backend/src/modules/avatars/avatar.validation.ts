import { z } from 'zod';

const emojiSchema = z
  .string()
  .trim()
  .min(1, 'Emoji is required')
  .max(20, 'Emoji is too long');

// Avatars can either be an emoji or an image. Image values may be absolute
// URLs (https://...) or paths served by this backend (e.g. avatars/x.png).
const imageUrlSchema = z
  .string()
  .trim()
  .max(2048, 'Image URL is too long')
  .refine(
    (value) =>
      value.length === 0 ||
      /^https?:\/\/\S+$/i.test(value) ||
      /^\/\S*$/.test(value) ||
      /^[A-Za-z0-9._-]+(\/[A-Za-z0-9._-]+)+$/.test(value),
    { message: 'Image URL must be an http(s) URL or a relative path' }
  );

export const createAvatarSchema = z.object({
  emoji: emojiSchema,
  imageUrl: imageUrlSchema.optional().nullable(),
  sortOrder: z.coerce.number().int().optional(),
  isActive: z.boolean().optional(),
});

export const updateAvatarSchema = z.object({
  emoji: emojiSchema.optional(),
  imageUrl: imageUrlSchema.optional().nullable(),
  sortOrder: z.coerce.number().int().optional(),
  isActive: z.boolean().optional(),
});
