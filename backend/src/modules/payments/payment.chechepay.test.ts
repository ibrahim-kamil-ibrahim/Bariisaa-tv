import { mockPrisma } from '../../../test/mocks/prisma.mock';

jest.mock('../../config/database', () => ({
  __esModule: true,
  default: mockPrisma,
}));

jest.mock('./chechepay.service', () => {
  const actual = jest.requireActual('./chechepay.service');
  return {
    ...actual,
    isChechepayConfigured: jest.fn(() => true),
    isChechepayWebhookConfigured: jest.fn(() => true),
    verifyWebhookSignature: jest.fn(),
    verifyTransaction: jest.fn(),
  };
});

import * as chechepay from './chechepay.service';
import * as paymentService from './payment.service';

const verifySignature = chechepay.verifyWebhookSignature as jest.Mock;
const verifyTransaction = chechepay.verifyTransaction as jest.Mock;

const future = () => new Date(Date.now() + 15 * 60 * 1000);
const past = () => new Date(Date.now() - 60 * 1000);

function makePayment(overrides: Record<string, any> = {}) {
  return {
    id: 'pay-1',
    userId: 'user-1',
    amount: 100,
    currency: 'ETB',
    gateway: 'CHECHEPAY',
    gatewayTransactionId: 'tx-1',
    txRef: 'nk-pay-1-abcd1234',
    status: 'PENDING',
    couponId: null,
    metadata: { quotedAmount: '100.00', totalAmount: '103.00' },
    expiresAt: future(),
    subscription: {
      id: 'sub-1',
      status: 'PENDING',
      startDate: new Date('2026-01-01T00:00:00Z'),
      endDate: new Date('2026-02-01T00:00:00Z'),
      plan: { id: 'plan-1', name: 'Pro', durationMonths: 1, price: 100, currency: 'ETB' },
    },
    ...overrides,
  };
}

function webhookBody(
  event = 'payment.succeeded',
  overrides: Record<string, any> = {}
): Buffer {
  return Buffer.from(
    JSON.stringify({
      event,
      created_at: '2026-06-17T20:14:05Z',
      data: {
        transaction_id: 'tx-1',
        tx_ref: 'nk-pay-1-abcd1234',
        amount: '103.00',
        currency: 'ETB',
        status: event === 'payment.succeeded' ? 'SUCCEEDED' : 'FAILED',
        ...overrides,
      },
    })
  );
}

function mockVerifiedSuccess(overrides: Record<string, any> = {}) {
  verifyTransaction.mockResolvedValue({
    transactionId: 'tx-1',
    txRef: 'nk-pay-1-abcd1234',
    status: 'SUCCEEDED',
    amount: '103.00',
    currency: 'ETB',
    paymentType: 'telebirr',
    isFinal: true,
    raw: {},
    ...overrides,
  });
}

const successResponse = {
  received: true,
};

describe('ChechePay webhook', () => {
  beforeEach(() => {
    verifySignature.mockReturnValue(true);
    mockPrisma.payment.findUnique.mockResolvedValue(makePayment());
    mockPrisma.paymentWebhookEvent.findUnique.mockResolvedValue(null);
    mockPrisma.paymentWebhookEvent.create.mockResolvedValue({ id: 'evt-1' });
    mockPrisma.paymentWebhookEvent.update.mockResolvedValue({});
    mockPrisma.payment.update.mockResolvedValue(makePayment({ status: 'COMPLETED' }));
    mockPrisma.subscription.update.mockResolvedValue({ id: 'sub-1', status: 'ACTIVE' });
    mockPrisma.couponUsage.findFirst.mockResolvedValue(null);
    mockPrisma.transactionLog.create.mockResolvedValue({});
  });

  it('rejects an invalid signature before touching the database', async () => {
    verifySignature.mockReturnValue(false);

    await expect(
      paymentService.handleChechepayWebhook(webhookBody(), 'bad-signature')
    ).rejects.toMatchObject({ statusCode: 401 });

    expect(mockPrisma.payment.findUnique).not.toHaveBeenCalled();
    expect(verifyTransaction).not.toHaveBeenCalled();
  });

  it('activates the subscription only after server-to-server verification', async () => {
    mockVerifiedSuccess();

    const result = await paymentService.handleChechepayWebhook(webhookBody(), 'signature');

    expect(result).toEqual(expect.objectContaining(successResponse));
    expect(verifyTransaction).toHaveBeenCalledWith('nk-pay-1-abcd1234');
    expect(mockPrisma.payment.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'pay-1' },
        data: expect.objectContaining({ status: 'COMPLETED' }),
      })
    );
    expect(mockPrisma.subscription.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'sub-1' },
        data: expect.objectContaining({ status: 'ACTIVE' }),
      })
    );
    expect(mockPrisma.paymentWebhookEvent.update).toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ processedAt: expect.any(Date) }) })
    );
  });

  it('is idempotent for duplicate webhook deliveries', async () => {
    mockPrisma.paymentWebhookEvent.findUnique.mockResolvedValue({
      id: 'evt-1',
      processedAt: new Date(),
    });

    const result = await paymentService.handleChechepayWebhook(webhookBody(), 'signature');

    expect(result).toEqual({ received: true, duplicate: true });
    expect(mockPrisma.payment.update).not.toHaveBeenCalled();
    expect(mockPrisma.subscription.update).not.toHaveBeenCalled();
  });

  it('treats a concurrent duplicate insert (P2002) as already processed', async () => {
    mockPrisma.paymentWebhookEvent.create.mockRejectedValue({ code: 'P2002' });

    const result = await paymentService.handleChechepayWebhook(webhookBody(), 'signature');

    expect(result).toEqual({ received: true, duplicate: true });
    expect(mockPrisma.payment.update).not.toHaveBeenCalled();
  });

  it('refuses to activate when the verified amount differs', async () => {
    mockVerifiedSuccess({ amount: '1.00' });

    await expect(
      paymentService.handleChechepayWebhook(webhookBody(), 'signature')
    ).rejects.toMatchObject({ statusCode: 409 });

    expect(mockPrisma.payment.update).not.toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ status: 'COMPLETED' }) })
    );
    expect(mockPrisma.subscription.update).not.toHaveBeenCalled();
  });

  it('refuses to activate when the verified currency differs', async () => {
    mockVerifiedSuccess({ currency: 'USD' });

    await expect(
      paymentService.handleChechepayWebhook(webhookBody(), 'signature')
    ).rejects.toMatchObject({ statusCode: 409 });

    expect(mockPrisma.subscription.update).not.toHaveBeenCalled();
  });

  it('does not activate when the provider still reports PENDING', async () => {
    mockVerifiedSuccess({ status: 'PENDING', isFinal: false });

    await expect(
      paymentService.handleChechepayWebhook(webhookBody(), 'signature')
    ).rejects.toMatchObject({ statusCode: 409 });

    expect(mockPrisma.subscription.update).not.toHaveBeenCalled();
  });

  it('marks failed payments and cancels the pending subscription', async () => {
    mockPrisma.payment.update.mockResolvedValue(makePayment({ status: 'FAILED' }));

    const result = await paymentService.handleChechepayWebhook(
      webhookBody('payment.failed'),
      'signature'
    );

    expect(result).toEqual(expect.objectContaining(successResponse));
    expect(mockPrisma.payment.update).toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ status: 'FAILED' }) })
    );
    expect(mockPrisma.subscription.update).toHaveBeenCalledWith(
      expect.objectContaining({ data: { status: 'CANCELLED' } })
    );
  });

  it('marks cancelled payments as failed', async () => {
    mockPrisma.payment.update.mockResolvedValue(makePayment({ status: 'FAILED' }));

    const result = await paymentService.handleChechepayWebhook(
      webhookBody('payment.canceled'),
      'signature'
    );

    expect(result).toEqual(expect.objectContaining(successResponse));
    expect(mockPrisma.payment.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ status: 'FAILED', providerStatus: 'CANCELLED' }),
      })
    );
  });

  it('expires payments on payment.expired', async () => {
    mockPrisma.payment.update.mockResolvedValue(makePayment({ status: 'EXPIRED' }));

    const result = await paymentService.handleChechepayWebhook(
      webhookBody('payment.expired'),
      'signature'
    );

    expect(result).toEqual(expect.objectContaining(successResponse));
    expect(mockPrisma.payment.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ status: 'EXPIRED' }),
      })
    );
  });

  it('acknowledges but ignores unknown payments', async () => {
    mockPrisma.payment.findUnique.mockResolvedValue(null);

    const result = await paymentService.handleChechepayWebhook(webhookBody(), 'signature');

    expect(result).toEqual({ received: true, ignored: true });
    expect(mockPrisma.payment.update).not.toHaveBeenCalled();
  });

  it('rejects a payload that is not valid JSON', async () => {
    await expect(
      paymentService.handleChechepayWebhook(Buffer.from('{bad'), 'signature')
    ).rejects.toMatchObject({ statusCode: 400 });
  });
});

describe('ChechePay payment status', () => {
  beforeEach(() => {
    mockPrisma.payment.findFirst.mockReset();
    mockPrisma.payment.findFirst.mockResolvedValue(makePayment());
    mockPrisma.payment.update.mockResolvedValue(makePayment({ status: 'COMPLETED' }));
    mockPrisma.subscription.update.mockResolvedValue({ id: 'sub-1', status: 'ACTIVE' });
    mockPrisma.couponUsage.findFirst.mockResolvedValue(null);
    mockPrisma.transactionLog.create.mockResolvedValue({});
  });

  it('completes a pending payment when the provider says SUCCEEDED', async () => {
    mockVerifiedSuccess();
    mockPrisma.payment.findFirst
      .mockResolvedValueOnce(makePayment())
      .mockResolvedValueOnce(makePayment({ status: 'COMPLETED' }));

    const result = await paymentService.getPaymentStatus('pay-1', 'user-1');

    expect(result.status).toBe('COMPLETED');
    expect(result.isFinal).toBe(true);
    expect(result.subscription?.status).toBe('PENDING');
  });

  it('keeps a genuinely pending payment pending', async () => {
    mockVerifiedSuccess({ status: 'PENDING', amount: null, isFinal: false });

    const result = await paymentService.getPaymentStatus('pay-1', 'user-1');

    expect(result.status).toBe('PENDING');
    expect(result.isFinal).toBe(false);
    expect(mockPrisma.payment.update).not.toHaveBeenCalled();
  });

  it('expires a pending payment whose checkout window has passed', async () => {
    mockVerifiedSuccess({ status: 'PENDING', amount: null, isFinal: false });
    mockPrisma.payment.findFirst
      .mockResolvedValueOnce(makePayment({ expiresAt: past() }))
      .mockResolvedValueOnce(makePayment({ expiresAt: past() }))
      .mockResolvedValueOnce(makePayment({ status: 'EXPIRED', expiresAt: past() }));
    mockPrisma.payment.update.mockResolvedValue(makePayment({ status: 'EXPIRED' }));

    const result = await paymentService.getPaymentStatus('pay-1', 'user-1');

    expect(result.status).toBe('EXPIRED');
    expect(mockPrisma.subscription.update).toHaveBeenCalledWith(
      expect.objectContaining({ data: { status: 'CANCELLED' } })
    );
  });

  it('expires an overdue payment even when the provider returns 404', async () => {
    verifyTransaction.mockRejectedValue(new Error('Transaction not found'));
    mockPrisma.payment.findFirst
      .mockResolvedValueOnce(makePayment({ expiresAt: past() }))
      .mockResolvedValueOnce(makePayment({ expiresAt: past() }))
      .mockResolvedValueOnce(makePayment({ status: 'EXPIRED', expiresAt: past() }));
    mockPrisma.payment.update.mockResolvedValue(makePayment({ status: 'EXPIRED' }));

    const result = await paymentService.getPaymentStatus('pay-1', 'user-1');

    expect(result.status).toBe('EXPIRED');
    expect(mockPrisma.payment.update).toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ status: 'EXPIRED' }) })
    );
  });

  it('rejects a payment that belongs to another user', async () => {
    mockPrisma.payment.findFirst.mockResolvedValue(null);
    await expect(paymentService.getPaymentStatus('pay-1', 'other')).rejects.toMatchObject({
      statusCode: 404,
    });
  });
});
