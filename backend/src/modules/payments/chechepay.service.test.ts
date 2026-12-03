import axios from 'axios';
import crypto from 'crypto';
import {
  amountMatches,
  computeWebhookSignature,
  generateTxRef,
  initializeTransaction,
  toAmountString,
  verifyTransaction,
  verifyWebhookSignature,
} from './chechepay.service';

describe('ChechePay client', () => {
  const post = jest.fn();
  const get = jest.fn();

  beforeEach(() => {
    post.mockReset();
    get.mockReset();
    jest.spyOn(axios, 'create').mockReturnValue({ post, get } as any);
  });

  afterEach(() => {
    jest.restoreAllMocks();
  });

  it('formats amounts as decimal strings', () => {
    expect(toAmountString(100)).toBe('100.00');
    expect(toAmountString(1537.5)).toBe('1537.50');
  });

  it('generates unique merchant references', () => {
    const a = generateTxRef('pay-1');
    const b = generateTxRef('pay-1');
    expect(a).toMatch(/^nk-pay-1-[a-f0-9]{8}$/);
    expect(a).not.toBe(b);
  });

  it('initializes a hosted checkout with the documented fields', async () => {
    post.mockResolvedValue({
      data: {
        transaction_id: 'tx-1',
        tx_ref: 'nk-pay-1-abcd1234',
        checkout_url: 'https://checkout.chechepay.com/checkout/abc',
        currency: 'ETB',
        quoted_amount: '100.00',
        amount: '103.00',
        base_amount: '100.00',
        total_amount: '103.00',
        fee_amount: '3.00',
        fee_inclusion_type: 'exclusive',
        expires_at: '2026-06-17T23:59:59Z',
      },
    });

    const result = await initializeTransaction({
      paymentId: 'pay-1',
      txRef: 'nk-pay-1-abcd1234',
      amount: 100,
      currency: 'ETB',
      payerName: 'Abebe Kebede',
      payerEmail: 'abebe@example.com',
      phoneNumber: '+251900000000',
    });

    expect(post).toHaveBeenCalledWith(
      '/transactions/initialize',
      expect.objectContaining({
        amount: '100.00',
        currency: 'ETB',
        tx_ref: 'nk-pay-1-abcd1234',
        phone_number: '+251900000000',
        payer_name: 'Abebe Kebede',
        payer_email: 'abebe@example.com',
        callback_url: expect.stringContaining('/api/v1/payments/webhooks/chechepay'),
        return_url: expect.stringContaining('/api/v1/payments/chechepay/return'),
      })
    );

    expect(result.transactionId).toBe('tx-1');
    expect(result.checkoutUrl).toContain('checkout.chechepay.com');
    expect(result.quotedAmount).toBe('100.00');
    expect(result.totalAmount).toBe('103.00');
    expect(result.expiresAt).toBeInstanceOf(Date);
  });

  it('rejects an incomplete initialize response', async () => {
    post.mockResolvedValue({ data: { tx_ref: 'nk-pay-1' } });
    await expect(
      initializeTransaction({ paymentId: 'pay-1', txRef: 'nk-pay-1', amount: 100, currency: 'ETB' })
    ).rejects.toMatchObject({ statusCode: 502 });
  });

  it('verifies with merchant-verify and normalizes the response', async () => {
    get.mockResolvedValue({
      data: {
        transaction_id: 'tx-1',
        tx_ref: 'nk-pay-1',
        status: 'SUCCEEDED',
        amount: '103.00',
        currency: 'etb',
        payment_type: 'telebirr',
        is_final: true,
      },
    });

    const result = await verifyTransaction('nk-pay-1');

    expect(get).toHaveBeenCalledWith('/transactions/merchant-verify/nk-pay-1?refresh=1');
    expect(result.status).toBe('SUCCEEDED');
    expect(result.currency).toBe('ETB');
    expect(result.amount).toBe('103.00');
    expect(result.isFinal).toBe(true);
  });

  it('falls back to the general verify endpoint on 404', async () => {
    const notFound: any = new Error('Not Found');
    notFound.isAxiosError = true;
    notFound.response = { status: 404, data: {} };

    get.mockRejectedValueOnce(notFound).mockResolvedValueOnce({
      data: { status: 'PENDING', tx_ref: 'nk-pay-1', amount: '103.00', currency: 'ETB' },
    });

    const result = await verifyTransaction('nk-pay-1');

    expect(get).toHaveBeenNthCalledWith(1, '/transactions/merchant-verify/nk-pay-1?refresh=1');
    expect(get).toHaveBeenNthCalledWith(2, '/transactions/verify/nk-pay-1?refresh=1');
    expect(result.status).toBe('PENDING');
    expect(result.isFinal).toBe(false);
  });

  it('verifies the webhook HMAC over the raw body only', () => {
    const raw = Buffer.from(JSON.stringify({ event: 'payment.succeeded' }));
    const signature = crypto
      .createHmac('sha256', process.env.CHECHEPAY_WEBHOOK_SECRET as string)
      .update(raw)
      .digest('hex');

    expect(computeWebhookSignature(raw)).toBe(signature);
    expect(verifyWebhookSignature(raw, signature)).toBe(true);
    expect(verifyWebhookSignature(Buffer.from('{"event":"payment.failed"}'), signature)).toBe(false);
    expect(verifyWebhookSignature(raw, 'deadbeef')).toBe(false);
    expect(verifyWebhookSignature(raw)).toBe(false);
  });

  it('compares amounts numerically within half a cent', () => {
    expect(amountMatches('103.00', ['103.00', '100.00'])).toBe(true);
    expect(amountMatches('103.0', ['103.00'])).toBe(true);
    expect(amountMatches('1.00', ['103.00'])).toBe(false);
    expect(amountMatches(null, ['103.00'])).toBe(false);
  });

  it('provides safe, detailed error message when ChechePay authentication fails (401)', async () => {
    const authError: any = new Error('Unauthorized');
    authError.isAxiosError = true;
    authError.response = {
      status: 401,
      data: { message: 'Access token expired' },
    };
    post.mockRejectedValue(authError);

    await expect(
      initializeTransaction({
        paymentId: 'pay-1',
        txRef: 'nk-pay-1',
        amount: 100,
        currency: 'ETB',
      })
    ).rejects.toMatchObject({
      statusCode: 503,
      message: 'ChechePay authentication failed: Access token expired',
    });
  });

  it('provides detailed validation error when ChechePay returns 400', async () => {
    const valError: any = new Error('Bad Request');
    valError.isAxiosError = true;
    valError.response = {
      status: 400,
      data: { message: 'Minimum amount is 10 ETB' },
    };
    post.mockRejectedValue(valError);

    await expect(
      initializeTransaction({
        paymentId: 'pay-1',
        txRef: 'nk-pay-1',
        amount: 5,
        currency: 'ETB',
      })
    ).rejects.toMatchObject({
      statusCode: 400,
      message: 'ChechePay validation failed: Minimum amount is 10 ETB',
    });
  });
});
