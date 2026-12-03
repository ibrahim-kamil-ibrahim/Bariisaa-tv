import { mockPrisma } from '../../../test/mocks/prisma.mock';

jest.mock('../../config/database', () => ({
  __esModule: true,
  default: mockPrisma,
}));

jest.mock('../../utils/email', () => ({
  sendSubscriptionReminder: jest.fn(),
}));

jest.mock('../../utils/push', () => ({
  sendPushToDevices: jest.fn(),
}));

jest.mock('../payments/chechepay.service', () => ({
  isChechepayConfigured: jest.fn(() => true),
  generateTxRef: jest.fn(() => 'nk-pay-1-testref'),
  initializeTransaction: jest.fn(),
}));

import * as chechepay from '../payments/chechepay.service';
import * as subscriptionService from './subscription.service';

const isConfigured = chechepay.isChechepayConfigured as jest.Mock;
const initializeTransaction = chechepay.initializeTransaction as jest.Mock;

const plan = (overrides: Record<string, any> = {}) => ({
  id: 'plan-1',
  name: 'Monthly Premium',
  durationMonths: 1,
  price: 100,
  currency: 'ETB',
  isActive: true,
  ...overrides,
});

describe('ChechePay subscription initialization', () => {
  beforeEach(() => {
    isConfigured.mockReturnValue(true);
    mockPrisma.subscriptionPlan.findUnique.mockResolvedValue(plan());
    mockPrisma.user.findUnique.mockResolvedValue({
      name: 'Abebe Kebede',
      email: 'abebe@example.com',
      phone: '+251900000000',
    });
    mockPrisma.payment.create.mockResolvedValue({ id: 'pay-1' });
    mockPrisma.payment.update.mockResolvedValue({ id: 'pay-1' });
    mockPrisma.transactionLog.create.mockResolvedValue({});
    mockPrisma.subscription.create.mockResolvedValue({ id: 'sub-1' });
  });

  it('rejects plans that are not priced in ETB', async () => {
    mockPrisma.subscriptionPlan.findUnique.mockResolvedValue(plan({ currency: 'USD' }));

    await expect(
      subscriptionService.subscribe('user-1', 'plan-1', undefined, 'CHECHEPAY')
    ).rejects.toMatchObject({ statusCode: 400 });

    expect(mockPrisma.payment.create).not.toHaveBeenCalled();
    expect(initializeTransaction).not.toHaveBeenCalled();
  });

  it('creates a hosted checkout and stores the provider references', async () => {
    initializeTransaction.mockResolvedValue({
      transactionId: 'tx-1',
      txRef: 'nk-pay-1-testref',
      checkoutUrl: 'https://checkout.chechepay.com/checkout/abc',
      currency: 'ETB',
      quotedAmount: '100.00',
      totalAmount: '103.00',
      baseAmount: '100.00',
      feeAmount: '3.00',
      feeInclusionType: 'exclusive',
      expiresAt: new Date('2026-06-17T23:59:59Z'),
    });

    const result = await subscriptionService.subscribe(
      'user-1',
      'plan-1',
      undefined,
      'CHECHEPAY'
    );

    expect(initializeTransaction).toHaveBeenCalledWith(
      expect.objectContaining({
        paymentId: 'pay-1',
        txRef: 'nk-pay-1-testref',
        amount: 100,
        currency: 'ETB',
        phoneNumber: '+251900000000',
        payerName: 'Abebe Kebede',
        payerEmail: 'abebe@example.com',
      })
    );
    expect(mockPrisma.payment.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'pay-1' },
        data: expect.objectContaining({
          gatewayTransactionId: 'tx-1',
          txRef: 'nk-pay-1-testref',
          checkoutUrl: 'https://checkout.chechepay.com/checkout/abc',
          providerStatus: 'PENDING',
        }),
      })
    );
    expect(result.paymentUrl).toBe('https://checkout.chechepay.com/checkout/abc');
    expect(result.checkoutInfo).toEqual(
      expect.objectContaining({
        provider: 'CHECHEPAY',
        mode: 'hosted',
        txRef: 'nk-pay-1-testref',
        transactionId: 'tx-1',
        totalAmount: '103.00',
      })
    );
    expect(result.subscriptionId).toBe('sub-1');
  });

  it('marks the payment FAILED when ChechePay initialization fails', async () => {
    initializeTransaction.mockRejectedValue(new Error('ChechePay is temporarily unavailable'));

    await expect(
      subscriptionService.subscribe('user-1', 'plan-1', undefined, 'CHECHEPAY')
    ).rejects.toThrow('ChechePay is temporarily unavailable');

    expect(mockPrisma.payment.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ status: 'FAILED' }),
      })
    );
    expect(mockPrisma.subscription.create).not.toHaveBeenCalled();
  });

  it('reports an unavailable gateway without creating a payment', async () => {
    isConfigured.mockReturnValue(false);

    await expect(
      subscriptionService.subscribe('user-1', 'plan-1', undefined, 'CHECHEPAY')
    ).rejects.toMatchObject({ statusCode: 503 });

    expect(mockPrisma.payment.create).not.toHaveBeenCalled();
  });
});
