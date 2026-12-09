const mockEnv: Record<string, string | number | undefined> = {
  SMS_ENABLED: 'true',
  SMS_PROVIDER: 'geezsms',
  GEEZSMS_TOKEN: 'test-token-abc123',
  GEEZSMS_SENDER: 'OneCo',
  GEEZSMS_SHORTCODE_ID: '1525',
  GEEZSMS_TIMEOUT_MS: 20000,
};

const mockLogs: string[] = [];

jest.mock('../config/environment', () => ({ env: mockEnv }));
jest.mock('./logger', () => ({
  __esModule: true,
  default: {
    info: (message: string) => mockLogs.push(message),
    warn: (message: string) => mockLogs.push(message),
    error: (message: string) => mockLogs.push(message),
  },
}));

import {
  SmsError,
  normalizeGeezPhone,
  sendOtpSms,
  sendSms,
  splitSmsMessage,
} from './sms';

type FetchMock = jest.Mock<Promise<Response>, [string, RequestInit?]>;

function jsonResponse(body: unknown, status = 200): Response {
  return {
    ok: status >= 200 && status < 300,
    status,
    text: async () => JSON.stringify(body),
  } as Response;
}

function installFetch(
  handler: (url: string, init?: RequestInit) => Promise<Response>
): FetchMock {
  const fetchMock = jest.fn(handler) as unknown as FetchMock;
  global.fetch = fetchMock as unknown as typeof fetch;
  return fetchMock;
}

const originalEnv = { ...mockEnv };

beforeEach(() => {
  mockLogs.length = 0;
  Object.assign(mockEnv, originalEnv);
});

afterEach(() => {
  jest.restoreAllMocks();
});

describe('normalizeGeezPhone', () => {
  it('accepts every Ethiopian spelling and returns 251XXXXXXXXX', () => {
    expect(normalizeGeezPhone('0980030903')).toBe('251980030903');
    expect(normalizeGeezPhone('980030903')).toBe('251980030903');
    expect(normalizeGeezPhone('251980030903')).toBe('251980030903');
    expect(normalizeGeezPhone('+251980030903')).toBe('251980030903');
    expect(normalizeGeezPhone('00251980030903')).toBe('251980030903');
    expect(normalizeGeezPhone('098 003 0903')).toBe('251980030903');
    expect(normalizeGeezPhone('0912345678')).toBe('251912345678');
    expect(normalizeGeezPhone('0712345678')).toBe('251712345678');
  });

  it('rejects short, malformed and dummy numbers', () => {
    expect(normalizeGeezPhone('')).toBeNull();
    expect(normalizeGeezPhone('12345')).toBeNull();
    expect(normalizeGeezPhone('0900000000')).toBeNull();
    expect(normalizeGeezPhone('09700000000')).toBeNull();
    expect(normalizeGeezPhone('251700000000')).toBeNull();
    expect(normalizeGeezPhone('0000000000')).toBeNull();
    expect(normalizeGeezPhone('251111111111')).toBeNull();
  });
});

describe('splitSmsMessage', () => {
  it('keeps a short message in one part', () => {
    const message = 'a'.repeat(160);
    expect(splitSmsMessage(message)).toEqual([message]);
  });

  it('splits messages longer than 160 into 153-character parts', () => {
    const message = 'b'.repeat(161);
    expect(splitSmsMessage(message)).toEqual(['b'.repeat(153), 'b'.repeat(8)]);
  });
});

describe('sendSms', () => {
  it('calls the GeezSMS GET endpoint with the documented query parameters', async () => {
    const fetchMock = installFetch(async () =>
      jsonResponse({ error: false, message: 'SMS sent successfully' })
    );

    const result = await sendSms('0980030903', 'Hello from Naik');

    expect(result).toMatchObject({
      sent: true,
      skipped: false,
      provider: 'geezsms',
      phone: '251980030903',
      chunks: 1,
    });

    expect(fetchMock).toHaveBeenCalledTimes(1);
    const [url, init] = fetchMock.mock.calls[0];
    expect(url.startsWith('https://api.geezsms.com/api/v1/sms/send?')).toBe(true);
    expect(init?.method).toBe('GET');

    const params = new URL(url).searchParams;
    expect(params.get('token')).toBe('test-token-abc123');
    expect(params.get('phone')).toBe('251980030903');
    expect(params.get('msg')).toBe('Hello from Naik');
    expect(params.get('sender')).toBe('OneCo');
    expect(params.get('shortcode_id')).toBe('1525');

    // Logs must never contain the token.
    expect(mockLogs.join('\n')).not.toContain('test-token-abc123');
    expect(mockLogs.join('\n')).toContain('phone=251980030903');
  });

  it('sends long messages as sequential 153-character parts', async () => {
    const fetchMock = installFetch(async () =>
      jsonResponse({ error: false })
    );
    const message = 'x'.repeat(320);

    const result = await sendSms('0980030903', message);

    expect(result.chunks).toBe(3);
    expect(fetchMock).toHaveBeenCalledTimes(3);
    const lengths = fetchMock.mock.calls.map(
      ([url]) => new URL(url).searchParams.get('msg')!.length
    );
    expect(lengths).toEqual([153, 153, 14]);
  });

  it('throws with the provider message when error is not false', async () => {
    installFetch(async () =>
      jsonResponse({ error: true, msg: 'Insufficient balance' })
    );

    await expect(sendSms('0980030903', 'Hello')).rejects.toMatchObject({
      name: 'SmsError',
      statusCode: 502,
    });
    expect(mockLogs.join('\n')).toContain('Insufficient balance');
    expect(mockLogs.join('\n')).not.toContain('test-token-abc123');
  });

  it('surfaces the 422 phone format body', async () => {
    installFetch(async () =>
      jsonResponse({ message: 'The phone number format is invalid.' }, 422)
    );

    await expect(sendSms('0980030903', 'Hello')).rejects.toThrow(
      /HTTP 422.*phone number format is invalid/
    );
  });

  it('skips safely when SMS_ENABLED is not true', async () => {
    mockEnv.SMS_ENABLED = 'false';
    const fetchMock = installFetch(async () => jsonResponse({ error: false }));

    const result = await sendSms('0980030903', 'Hello');

    expect(result.sent).toBe(false);
    expect(result.skipped).toBe(true);
    expect(result.reason).toContain('SMS_ENABLED');
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('skips safely when the token is missing', async () => {
    mockEnv.GEEZSMS_TOKEN = '';
    const fetchMock = installFetch(async () => jsonResponse({ error: false }));

    const result = await sendSms('0980030903', 'Hello');

    expect(result.skipped).toBe(true);
    expect(result.reason).toContain('GEEZSMS_TOKEN');
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('rejects dummy recipients without calling the provider', async () => {
    const fetchMock = installFetch(async () => jsonResponse({ error: false }));

    await expect(sendSms('0900000000', 'Hello')).rejects.toBeInstanceOf(
      SmsError
    );
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('wraps network failures in SmsError', async () => {
    installFetch(async () => {
      throw new Error('getaddrinfo ENOTFOUND api.geezsms.com');
    });

    await expect(sendSms('0980030903', 'Hello')).rejects.toThrow(
      /GeezSMS request failed/
    );
  });
});

describe('sendOtpSms', () => {
  it('fails loudly when SMS is disabled so the app does not claim success', async () => {
    mockEnv.SMS_ENABLED = 'false';

    await expect(sendOtpSms('0980030903', '123456')).rejects.toMatchObject({
      name: 'SmsError',
      userMessage: expect.stringContaining('SMS delivery is not available'),
    });
  });
});
