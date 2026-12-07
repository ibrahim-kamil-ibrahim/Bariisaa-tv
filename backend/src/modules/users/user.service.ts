import bcrypt from 'bcrypt';
import crypto from 'crypto';
import { UserStatus } from '@prisma/client';
import prisma from '../../config/database';
import { AppError } from '../../middleware/errorHandler';
import { uploadFile } from '../../utils/signedUrl';

const BCRYPT_ROUNDS = 12;

export async function getProfile(userId: string) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: {
      id: true,
      email: true,
      phone: true,
      name: true,
      avatarUrl: true,
      emailVerified: true,
      phoneVerified: true,
      status: true,
      preferredLanguage: true,
      profileData: true,
      createdAt: true,
      updatedAt: true,
      subscriptions: {
        where: { status: 'ACTIVE' },
        include: { plan: true },
        orderBy: { createdAt: 'desc' },
        take: 1,
      },
      _count: {
        select: { devices: true },
      },
    },
  });

  if (!user) throw new AppError('User not found', 404);

  return {
    ...user,
    activeSubscription: user.subscriptions[0] || null,
    deviceCount: user._count.devices,
    subscriptions: undefined,
    _count: undefined,
  };
}

export async function updateProfile(userId: string, data: { name?: string; preferredLanguage?: string }) {
  const user = await prisma.user.update({
    where: { id: userId },
    data,
    select: {
      id: true,
      email: true,
      phone: true,
      name: true,
      avatarUrl: true,
      emailVerified: true,
      phoneVerified: true,
      status: true,
      preferredLanguage: true,
      profileData: true,
      updatedAt: true,
    },
  });

  return user;
}

export async function updateAvatar(
  userId: string,
  fileBuffer: Buffer,
  originalName: string,
  contentType: string
) {
  const key = await uploadFile(fileBuffer, originalName, contentType, 'avatars');

  const user = await prisma.user.update({
    where: { id: userId },
    data: { avatarUrl: key },
    select: { id: true, avatarUrl: true },
  });

  return user;
}

/**
 * Sets the avatar from the same catalog used in signup step 4.
 *
 * `avatar` is either an active catalog image URL/path or an emoji. Arbitrary
 * URLs are rejected so users cannot point their avatar at external content.
 */
export async function selectAvatar(userId: string, avatar: string) {
  const value = avatar.trim();
  if (!value) throw new AppError('Avatar is required', 400);

  const inCatalog = await prisma.avatar.findFirst({
    where: {
      isActive: true,
      OR: [{ emoji: value }, { imageUrl: value }],
    },
    select: { id: true },
  });

  const isEmojiFallback =
    value.length <= 16 && !value.includes('/') && !value.includes(':');

  if (!inCatalog && !isEmojiFallback) {
    throw new AppError('Unknown avatar. Choose one from the list.', 400);
  }

  return prisma.user.update({
    where: { id: userId },
    data: { avatarUrl: value },
    select: { id: true, avatarUrl: true },
  });
}

export async function getDevices(userId: string) {
  const devices = await prisma.device.findMany({
    where: { userId },
    orderBy: { lastActiveAt: 'desc' },
  });

  return devices;
}

export async function removeDevice(userId: string, deviceId: string) {
  const device = await prisma.device.findFirst({
    where: { id: deviceId, userId },
  });

  if (!device) throw new AppError('Device not found', 404);

  await prisma.device.delete({ where: { id: deviceId } });

  return { message: 'Device removed successfully' };
}

export async function listUsers(
  page: number,
  limit: number,
  search?: string,
  status?: string,
  access?: 'paid' | 'free'
) {
  const where: Record<string, unknown> = {};

  if (search) {
    where.OR = [
      { name: { contains: search, mode: 'insensitive' } },
      { email: { contains: search, mode: 'insensitive' } },
      { phone: { contains: search, mode: 'insensitive' } },
    ];
  }

  if (status) {
    where.status = status;
  }

  // Paid = has a currently active, non-expired subscription.
  const activeSubscription = { status: 'ACTIVE' as const, endDate: { gt: new Date() } };
  if (access === 'paid') {
    where.subscriptions = { some: activeSubscription };
  } else if (access === 'free') {
    where.subscriptions = { none: activeSubscription };
  }

  const [users, total, totalAll, activeCount, paidCount, freeCount] = await Promise.all([
    prisma.user.findMany({
      where,
      skip: (page - 1) * limit,
      take: limit,
      orderBy: { createdAt: 'desc' },
      select: {
        id: true,
        email: true,
        phone: true,
        name: true,
        avatarUrl: true,
        status: true,
        emailVerified: true,
        phoneVerified: true,
        createdAt: true,
        _count: {
          select: { devices: true, subscriptions: true },
        },
        subscriptions: {
          where: activeSubscription,
          orderBy: { endDate: 'desc' },
          take: 1,
          select: {
            id: true,
            status: true,
            startDate: true,
            endDate: true,
            plan: { select: { id: true, name: true } },
          },
        },
        roles: {
          include: { role: { select: { id: true, name: true, description: true } } },
        },
      },
    }),
    prisma.user.count({ where }),
    prisma.user.count(),
    prisma.user.count({ where: { status: 'ACTIVE' } }),
    prisma.user.count({ where: { subscriptions: { some: activeSubscription } } }),
    prisma.user.count({ where: { subscriptions: { none: activeSubscription } } }),
  ]);

  return {
    users,
    total,
    counts: { total: totalAll, active: activeCount, paid: paidCount, free: freeCount },
  };
}

export async function getUserById(userId: string) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    include: {
      subscriptions: {
        include: { plan: true },
        orderBy: { createdAt: 'desc' },
      },
      devices: {
        orderBy: { lastActiveAt: 'desc' },
      },
      payments: {
        orderBy: { createdAt: 'desc' },
        take: 20,
      },
      roles: {
        include: { role: true },
      },
    },
  });

  if (!user) throw new AppError('User not found', 404);

  return user;
}

export async function updateUserStatus(userId: string, status: UserStatus) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw new AppError('User not found', 404);

  const updated = await prisma.user.update({
    where: { id: userId },
    data: { status },
    select: { id: true, name: true, status: true, updatedAt: true },
  });

  return updated;
}

export async function deleteUser(userId: string) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw new AppError('User not found', 404);

  await prisma.user.delete({ where: { id: userId } });

  return { message: 'User deleted successfully' };
}

export async function bulkDeleteUsers(ids: string[]) {
  if (!ids.length) throw new AppError('No users selected', 400);
  await prisma.user.deleteMany({ where: { id: { in: ids } } });
  return { deleted: ids.length };
}

export async function bulkUpdateStatus(ids: string[], status: UserStatus) {
  if (!ids.length) throw new AppError('No users selected', 400);
  await prisma.user.updateMany({ where: { id: { in: ids } }, data: { status } });
  return { updated: ids.length };
}

export async function adminResetPassword(userId: string, newPassword?: string) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw new AppError('User not found', 404);

  const password = newPassword || crypto.randomBytes(8).toString('base64url');
  const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);

  await prisma.$transaction([
    prisma.user.update({
      where: { id: userId },
      data: { passwordHash },
    }),
    prisma.refreshToken.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    }),
  ]);

  return { tempPassword: password };
}

export async function assignUserRoles(userId: string, roleIds: string[], actorId: string, actorRoles: string[]) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    include: { roles: { include: { role: true } } },
  });
  if (!user) throw new AppError('User not found', 404);

  const uniqueRoleIds = [...new Set(roleIds)];
  const roles = uniqueRoleIds.length
    ? await prisma.role.findMany({ where: { id: { in: uniqueRoleIds } } })
    : [];
  if (roles.length !== uniqueRoleIds.length) throw new AppError('One or more roles do not exist', 400);

  const hadSuperAdmin = user.roles.some((r) => r.role.name === 'super_admin');
  const keepsSuperAdmin = roles.some((r) => r.name === 'super_admin');
  if (hadSuperAdmin && !keepsSuperAdmin) {
    const actorIsSuperAdmin = actorRoles.includes('super_admin');
    if (!actorIsSuperAdmin) throw new AppError('Only a super admin can remove the super admin role', 403);
    if (actorId === userId) throw new AppError('You cannot remove your own super admin role', 403);
  }

  await prisma.$transaction([
    prisma.userRole.deleteMany({ where: { userId } }),
    ...roles.map((role) => prisma.userRole.create({ data: { userId, roleId: role.id } })),
  ]);

  return {
    userId,
    roles: roles.map((r) => ({ id: r.id, name: r.name, description: r.description })),
  };
}
