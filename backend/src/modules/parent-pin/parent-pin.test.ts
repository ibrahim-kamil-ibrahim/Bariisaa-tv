import crypto from 'crypto';
import jwt from 'jsonwebtoken';
import bcrypt from 'bcrypt';
import { mockPrisma } from '../../../test/mocks/prisma.mock';

jest.mock('../../config/database', () => ({
  __esModule: true,
  default: mockPrisma,
}));

jest.mock('../../config/environment', () => ({
  env: {
    ENCRYPTION_KEY: 'test-encryption-key-with-enough-length',
    PARENT_ID_SUBJECT_PEPPER: 'test-pepper-with-enough-length',
    FAYDA_ISSUER: 'https://idp.example.test',
    FAYDA_AUTHORIZATION_ENDPOINT: 'https://idp.example.test/authorize',
    FAYDA_TOKEN_ENDPOINT: 'https://idp.example.test/token',
    FAYDA_JWKS_URI: 'https://idp.example.test/jwks',
    FAYDA_CLIENT_ID: 'parent-pin-client',
    FAYDA_CLIENT_SECRET: 'client-secret',
    FAYDA_REDIRECT_URI: 'bariisaatv://fayda-callback',
    FAYDA_SCOPE: 'openid profile',
    FAYDA_TIMEOUT_MS: 5000,
    FAYDA_PRIVATE_KEY_ALG: 'RS256',
    SMTP_PASS: 'test-smtp-pass',
    AT_API_KEY: 'test-at-key',
  },
}));

jest.mock('../../utils/email', () => ({
  sendOtpEmail: jest.fn().mockResolvedValue(undefined),
}));

jest.mock('../../utils/sms', () => ({
  isSmsConfigured: jest.fn().mockReturnValue(true),
  sendOtpSms: jest.fn().mockResolvedValue(undefined),
}));

jest.mock('../../utils/otp', () => ({
  createOtp: jest.fn().mockResolvedValue('123456'),
  verifyOtp: jest.fn(),
}));

import * as parentPinService from './parent-pin.service';
import * as nationalIdService from './national-id.service';
import { sendOtpEmail } from '../../utils/email';
import { sendOtpSms } from '../../utils/sms';
import { verifyOtp } from '../../utils/otp';

const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', {
  modulusLength: 2048,
});
const publicJwk = publicKey.export({ format: 'jwk' });

function idToken(
  claims: Record<string, unknown>,
  options: { nonce?: string; expiresIn?: number; key?: crypto.KeyObject } = {}
): string {
  return jwt.sign(
    {
      iss: 'https://idp.example.test',
      aud: 'parent-pin-client',
      sub: 'fayda-subject-123',
      nonce: options.nonce ?? 'expected-nonce',
      ...claims,
    },
    options.key ?? privateKey,
    {
      algorithm: 'RS256',
      keyid: 'test-key',
      expiresIn: options.expiresIn ?? 300,
    }
  );
}

const activeRequest = {
  id: 'req-1',
  state: 'state-1',
  userId: 'user-1',
  nonce: 'expected-nonce',
  codeVerifier: 'verifier',
  redirectUri: 'bariisaatv://fayda-callback',
  expiresAt: new Date(Date.now() + 60_000),
  usedAt: null,
};

function mockProviderFetch(token: string) {
  return jest.fn(async (url: string) => {
    if (String(url).includes('/token')) {
      return {
        ok: true,
        json: async () => ({ id_token: token }),
      } as unknown as Response;
    }
    return {
      ok: true,
      json: async () => ({ keys: [{ ...publicJwk, kid: 'test-key' }] }),
    } as unknown as Response;
  });
}

describe('Parent PIN service', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockPrisma.auditLog.count.mockResolvedValue(0);
    mockPrisma.auditLog.create.mockResolvedValue({});
    mockPrisma.parentVerificationToken.create.mockResolvedValue({});
    mockPrisma.parentVerificationToken.updateMany.mockResolvedValue({ count: 1 });
    mockPrisma.parentPin.upsert.mockResolvedValue({});
  });

  it('issues an email code and returns a 10-minute single-use verification token', async () => {
    mockPrisma.user.findUnique.mockResolvedValue({
      email: 'parent@example.com',
      phone: null,
      emailVerified: true,
      phoneVerified: false,
    });
    mockPrisma.parentVerificationToken.create.mockResolvedValue({ id: 'vt-1' });

    const sent = await parentPinService.startCodeVerification('user-1', 'email');
    expect(sent.channel).toBe('email');
    expect(sent.sentTo).toBe('pa****@example.com');
    expect(sendOtpEmail).toHaveBeenCalledWith('parent@example.com', '123456');

    (verifyOtp as jest.Mock).mockResolvedValue(true);
    const issued = await parentPinService.verifyCode('user-1', 'email', '123456');

    expect(issued.method).toBe('email');
    expect(issued.expiresAt.getTime()).toBeGreaterThan(Date.now() + 9 * 60 * 1000);
    expect(mockPrisma.parentVerificationToken.create).toHaveBeenCalledTimes(1);
    expect(mockPrisma.parentVerificationToken.create.mock.calls[0][0].data.tokenHash)
      .not.toBe(issued.verificationToken);
  });

  it('falls back cleanly when the account has no verified phone', async () => {
    mockPrisma.user.findUnique.mockResolvedValue({
      email: null,
      phone: '+251911000000',
      emailVerified: false,
      phoneVerified: false,
    });

    await expect(
      parentPinService.startCodeVerification('user-1', 'sms')
    ).rejects.toMatchObject({ statusCode: 400 });
    expect(sendOtpSms).not.toHaveBeenCalled();
  });

  it('rejects an invalid verification token and accepts it only once', async () => {
    const raw = 'single-use-token';
    const record = {
      id: 'vt-1',
      userId: 'user-1',
      tokenHash: parentPinService.hashVerificationToken(raw),
      method: 'email',
      expiresAt: new Date(Date.now() + 60_000),
      usedAt: null,
    };

    mockPrisma.parentVerificationToken.findUnique.mockResolvedValueOnce(record);
    await expect(
      parentPinService.consumeVerificationToken('user-1', raw)
    ).resolves.toBe('email');

    mockPrisma.parentVerificationToken.findUnique.mockResolvedValueOnce({
      ...record,
      usedAt: new Date(),
    });
    await expect(
      parentPinService.consumeVerificationToken('user-1', raw)
    ).rejects.toMatchObject({ statusCode: 400 });
  });

  it('rejects an expired verification token', async () => {
    const raw = 'expired-token';
    mockPrisma.parentVerificationToken.findUnique.mockResolvedValueOnce({
      id: 'vt-2',
      userId: 'user-1',
      tokenHash: parentPinService.hashVerificationToken(raw),
      method: 'sms',
      expiresAt: new Date(Date.now() - 1000),
      usedAt: null,
    });

    await expect(
      parentPinService.consumeVerificationToken('user-1', raw)
    ).rejects.toMatchObject({ statusCode: 400 });
  });

  it('hashes the PIN and never stores the plain PIN', async () => {
    mockPrisma.parentVerificationToken.findUnique.mockResolvedValue({
      id: 'vt-3',
      userId: 'user-1',
      tokenHash: parentPinService.hashVerificationToken('raw-token'),
      method: 'sms',
      expiresAt: new Date(Date.now() + 60_000),
      usedAt: null,
    });

    await parentPinService.setPin('user-1', '2580', 'raw-token', 'set');

    const stored = mockPrisma.parentPin.upsert.mock.calls[0][0];
    expect(stored.create.pinHash).not.toBe('2580');
    expect(await bcrypt.compare('2580', stored.create.pinHash)).toBe(true);
    expect(mockPrisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ action: 'PARENT_PIN_SET' }),
      })
    );
  });
});

describe('National ID verification', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockPrisma.auditLog.count.mockResolvedValue(0);
    mockPrisma.auditLog.create.mockResolvedValue({});
    mockPrisma.nationalIdAuthRequest.create.mockResolvedValue({});
    mockPrisma.nationalIdAuthRequest.update.mockResolvedValue({});
    mockPrisma.nationalIdAuthRequest.updateMany.mockResolvedValue({ count: 1 });
    mockPrisma.parentVerificationToken.create.mockResolvedValue({ id: 'vt-1' });
    mockPrisma.parentIdentityLink.create.mockResolvedValue({});
    mockPrisma.parentIdentityLink.update.mockResolvedValue({});
  });

  it('returns an authorization URL with state, nonce and PKCE S256', async () => {
    const start = await nationalIdService.startNationalIdVerification('user-1');
    const url = new URL(start.authorizationUrl);

    expect(url.searchParams.get('state')).toBe(start.state);
    expect(url.searchParams.get('nonce')).toBe(start.nonce);
    expect(url.searchParams.get('code_challenge_method')).toBe('S256');
    expect(url.searchParams.get('redirect_uri')).toBe('bariisaatv://fayda-callback');
    expect(mockPrisma.nationalIdAuthRequest.create).toHaveBeenCalled();
  });

  it('rejects an unknown state', async () => {
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce(null);

    await expect(
      nationalIdService.completeNationalIdVerification('user-1', 'code', 'unknown')
    ).rejects.toMatchObject({ statusCode: 400 });

    expect(mockPrisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'PARENT_NATIONAL_ID_FAILED',
          details: expect.objectContaining({ reason: 'state_invalid' }),
        }),
      })
    );
  });

  it('rejects an expired state', async () => {
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce({
      ...activeRequest,
      expiresAt: new Date(Date.now() - 1000),
    });

    await expect(
      nationalIdService.completeNationalIdVerification('user-1', 'code', 'state-1')
    ).rejects.toMatchObject({ statusCode: 400 });
  });

  it('rejects a mismatched nonce', async () => {
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce(activeRequest);
    const token = idToken({ nonce: 'wrong-nonce' });
    global.fetch = mockProviderFetch(token) as unknown as typeof fetch;

    await expect(
      nationalIdService.completeNationalIdVerification('user-1', 'code', 'state-1')
    ).rejects.toMatchObject({ statusCode: 401 });
  });

  it('rejects an expired ID token', async () => {
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce(activeRequest);
    const token = idToken({}, { expiresIn: -60 });
    global.fetch = mockProviderFetch(token) as unknown as typeof fetch;

    await expect(
      nationalIdService.completeNationalIdVerification('user-1', 'code', 'state-1')
    ).rejects.toMatchObject({ statusCode: 401 });
  });

  it('rejects an ID token signed by the wrong key', async () => {
    const { privateKey: otherKey } = crypto.generateKeyPairSync('rsa', {
      modulusLength: 2048,
    });
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce(activeRequest);
    const token = idToken({}, { key: otherKey });
    global.fetch = mockProviderFetch(token) as unknown as typeof fetch;

    await expect(
      nationalIdService.completeNationalIdVerification('user-1', 'code', 'state-1')
    ).rejects.toMatchObject({ statusCode: 401 });
  });

  it('links a matching subject without storing the raw ID number', async () => {
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce(activeRequest);
    mockPrisma.parentIdentityLink.findUnique
      .mockResolvedValueOnce(null)
      .mockResolvedValueOnce(null);
    const token = idToken({ sub: 'FIN-1234567890' });
    global.fetch = mockProviderFetch(token) as unknown as typeof fetch;

    const result = await nationalIdService.completeNationalIdVerification(
      'user-1',
      'code',
      'state-1'
    );

    expect(result.method).toBe('national_id');
    const link = mockPrisma.parentIdentityLink.create.mock.calls[0][0].data;
    expect(link.subjectHash).toBe(
      parentPinService.hashSubjectIdentifier('FIN-1234567890')
    );
    expect(JSON.stringify(link)).not.toContain('FIN-1234567890');

    const auditPayloads = mockPrisma.auditLog.create.mock.calls
      .map((call: any[]) => JSON.stringify(call[0]))
      .join(' ');
    expect(auditPayloads).not.toContain('FIN-1234567890');
  });

  it('rejects a subject already linked to another account', async () => {
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce(activeRequest);
    mockPrisma.parentIdentityLink.findUnique
      .mockResolvedValueOnce(null)
      .mockResolvedValueOnce({
        userId: 'another-parent',
        subjectHash: parentPinService.hashSubjectIdentifier('FIN-1234567890'),
      });
    const token = idToken({ sub: 'FIN-1234567890' });
    global.fetch = mockProviderFetch(token) as unknown as typeof fetch;

    await expect(
      nationalIdService.completeNationalIdVerification('user-1', 'code', 'state-1')
    ).rejects.toMatchObject({ statusCode: 409 });

    expect(mockPrisma.parentIdentityLink.create).not.toHaveBeenCalled();
  });

  it('rejects a subject that differs from the linked one', async () => {
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce(activeRequest);
    mockPrisma.parentIdentityLink.findUnique.mockResolvedValueOnce({
      userId: 'user-1',
      subjectHash: parentPinService.hashSubjectIdentifier('other-subject'),
    });
    const token = idToken({ sub: 'FIN-1234567890' });
    global.fetch = mockProviderFetch(token) as unknown as typeof fetch;

    await expect(
      nationalIdService.completeNationalIdVerification('user-1', 'code', 'state-1')
    ).rejects.toMatchObject({ statusCode: 403 });

    expect(mockPrisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'PARENT_NATIONAL_ID_FAILED',
          details: expect.objectContaining({ reason: 'subject_mismatch' }),
        }),
      })
    );
  });

  it('rejects an underage identity when a birthdate claim is present', async () => {
    mockPrisma.nationalIdAuthRequest.findUnique.mockResolvedValueOnce(activeRequest);
    const token = idToken({ birthdate: '2015-01-01' });
    global.fetch = mockProviderFetch(token) as unknown as typeof fetch;

    await expect(
      nationalIdService.completeNationalIdVerification('user-1', 'code', 'state-1')
    ).rejects.toMatchObject({ statusCode: 403 });
  });

  it('throttles after five failed attempts in an hour', async () => {
    mockPrisma.auditLog.count.mockResolvedValue(5);

    await expect(
      nationalIdService.startNationalIdVerification('user-1')
    ).rejects.toMatchObject({ statusCode: 429 });
  });
});
