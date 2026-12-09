import { normalizePhone, phoneLookupVariants, toE164Number } from './phone';

describe('normalizePhone', () => {
  it('accepts every Ethiopian mobile spelling and returns 9 digits', () => {
    const expected = '980030903';
    expect(normalizePhone('0980030903')).toBe(expected);
    expect(normalizePhone('980030903')).toBe(expected);
    expect(normalizePhone('251980030903')).toBe(expected);
    expect(normalizePhone('+251980030903')).toBe(expected);
    expect(normalizePhone('00251980030903')).toBe(expected);
    expect(normalizePhone('+251 98 003 0903')).toBe(expected);
    expect(normalizePhone('098-003-0903')).toBe(expected);
  });

  it('does not double-strip numbers that merely start with 251', () => {
    // 9 digits starting with "251" is not a valid mobile and must not be
    // truncated; validation is toE164Number's job.
    expect(normalizePhone('251234567')).toBe('251234567');
  });
});

describe('toE164Number', () => {
  it('returns +2519XXXXXXXX for every accepted spelling', () => {
    expect(toE164Number('0980030903')).toBe('+251980030903');
    expect(toE164Number('980030903')).toBe('+251980030903');
    expect(toE164Number('251980030903')).toBe('+251980030903');
    expect(toE164Number('+251980030903')).toBe('+251980030903');
  });

  it('rejects landlines and malformed numbers', () => {
    expect(() => toE164Number('0111234567')).toThrow(/valid Ethiopian mobile/);
    expect(() => toE164Number('12345')).toThrow(/valid Ethiopian mobile/);
    expect(() => toE164Number('')).toThrow(/valid Ethiopian mobile/);
  });
});

describe('phoneLookupVariants', () => {
  it('covers every storage spelling a legacy row may use', () => {
    expect(phoneLookupVariants('0980030903')).toEqual([
      '980030903',
      '251980030903',
      '+251980030903',
      '0980030903',
    ]);
  });

  it('keeps the raw value when it is a distinct spelling', () => {
    expect(phoneLookupVariants('+251980030903')).toEqual([
      '980030903',
      '251980030903',
      '+251980030903',
      '0980030903',
    ]);
  });
});
