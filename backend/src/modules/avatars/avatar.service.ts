import path from 'path';
import sharp from 'sharp';
import prisma from '../../config/database';
import { AppError } from '../../middleware/errorHandler';
import { uploadFile } from '../../utils/signedUrl';

export async function listAvatars(includeInactive = false) {
  return prisma.avatar.findMany({
    where: includeInactive ? undefined : { isActive: true },
    orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
  });
}

function normalizeImageUrl(imageUrl?: string | null): string | null {
  const trimmed = imageUrl?.trim();
  return trimmed ? trimmed : null;
}

async function assertEmojiAvailable(emoji: string, excludeId?: string) {
  const duplicate = await prisma.avatar.findFirst({
    where: {
      emoji,
      ...(excludeId ? { NOT: { id: excludeId } } : {}),
    },
    select: { id: true },
  });
  if (duplicate) {
    throw new AppError('An avatar with this emoji already exists', 409);
  }
}

export async function createAvatar(data: {
  emoji: string;
  imageUrl?: string | null;
  sortOrder?: number;
  isActive?: boolean;
}) {
  const emoji = data.emoji.trim();
  const imageUrl = normalizeImageUrl(data.imageUrl);
  // Emoji-only avatars must be unique; image avatars may share a fallback label.
  if (!imageUrl) {
    await assertEmojiAvailable(emoji);
  }

  return prisma.avatar.create({
    data: {
      emoji,
      imageUrl,
      sortOrder: data.sortOrder ?? 0,
      isActive: data.isActive ?? true,
    },
  });
}

export async function updateAvatar(
  id: string,
  data: { emoji?: string; imageUrl?: string | null; sortOrder?: number; isActive?: boolean }
) {
  const existing = await prisma.avatar.findUnique({ where: { id } });
  if (!existing) throw new AppError('Avatar not found', 404);

  const emoji = data.emoji?.trim();
  if (emoji && emoji !== existing.emoji) {
    await assertEmojiAvailable(emoji, id);
  }

  return prisma.avatar.update({
    where: { id },
    data: {
      ...(emoji !== undefined && { emoji }),
      ...(data.imageUrl !== undefined && { imageUrl: normalizeImageUrl(data.imageUrl) }),
      ...(data.sortOrder !== undefined && { sortOrder: data.sortOrder }),
      ...(data.isActive !== undefined && { isActive: data.isActive }),
    },
  });
}

function labelFromFilename(originalName: string): string {
  const base = path
    .basename(originalName, path.extname(originalName))
    .replace(/[_-]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
  return (base || 'Image').slice(0, 20);
}

/**
 * Store admin-uploaded avatar images. Each file is auto-rotated, cropped to a
 * square and converted to WebP so every avatar has a consistent size/format.
 */
export async function uploadAvatars(files: Express.Multer.File[]) {
  const aggregate = await prisma.avatar.aggregate({ _max: { sortOrder: true } });
  let nextSortOrder = (aggregate._max.sortOrder ?? -1) + 1;

  const created = [];
  const failed: { name: string; error: string }[] = [];

  for (const file of files) {
    try {
      const processed = await sharp(file.buffer)
        .rotate()
        .resize(256, 256, { fit: 'cover', position: 'centre' })
        .webp({ quality: 85 })
        .toBuffer();

      const imageUrl = await uploadFile(processed, 'avatar.webp', 'image/webp', 'avatars');
      const avatar = await prisma.avatar.create({
        data: {
          emoji: labelFromFilename(file.originalname),
          imageUrl,
          sortOrder: nextSortOrder++,
          isActive: true,
        },
      });
      created.push(avatar);
    } catch (error) {
      failed.push({
        name: file.originalname,
        error: error instanceof Error ? error.message : 'Upload failed',
      });
    }
  }

  return { created, failed };
}

export async function deleteAvatar(id: string) {
  const existing = await prisma.avatar.findUnique({ where: { id } });
  if (!existing) throw new AppError('Avatar not found', 404);

  await prisma.avatar.delete({ where: { id } });
  return { message: 'Avatar deleted successfully' };
}
