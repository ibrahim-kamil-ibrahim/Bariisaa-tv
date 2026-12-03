/* eslint-disable @typescript-eslint/no-explicit-any */

const createMockModel = () => ({
  findUnique: jest.fn(),
  findFirst: jest.fn(),
  findMany: jest.fn(),
  create: jest.fn(),
  update: jest.fn(),
  updateMany: jest.fn(),
  upsert: jest.fn(),
  delete: jest.fn(),
  deleteMany: jest.fn(),
  count: jest.fn(),
});

export const mockPrisma: any = {
  user: createMockModel(),
  refreshToken: createMockModel(),
  emailVerification: createMockModel(),
  passwordReset: createMockModel(),
  otpCode: createMockModel(),
  parentPin: createMockModel(),
  parentIdentityLink: createMockModel(),
  parentVerificationToken: createMockModel(),
  nationalIdAuthRequest: createMockModel(),
  auditLog: createMockModel(),
  book: createMockModel(),
  mediaFile: createMockModel(),
  subscription: createMockModel(),
  subscriptionPlan: createMockModel(),
  payment: createMockModel(),
  paymentWebhookEvent: createMockModel(),
  coupon: createMockModel(),
  couponUsage: createMockModel(),
  transactionLog: createMockModel(),
  appSetting: createMockModel(),
  userRole: createMockModel(),
  role: createMockModel(),
  rolePermission: createMockModel(),
  permission: createMockModel(),
  $transaction: jest.fn((cb: any) =>
    typeof cb === 'function' ? cb(mockPrisma) : Promise.all(cb)
  ),
};

// Reasonable defaults for lookups that run on happy paths (e.g. login
// now resolves the user's role names via userRole.findMany).
mockPrisma.userRole.findMany.mockResolvedValue([]);
mockPrisma.role.findMany.mockResolvedValue([]);

jest.mock('../../src/config/database', () => ({
  __esModule: true,
  default: mockPrisma,
}));
