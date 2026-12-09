/**
 * Phone number helpers.
 *
 * Ethiopian mobile numbers are stored as the 9-digit national significant
 * number (e.g. `980030903`) and handed to SMS gateways in E.164 form
 * (`+251980030903`). Different clients send `0980030903`, `980030903`,
 * `251980030903` or `+251980030903`; all of them must collapse to the same
 * stored value, otherwise an account created with one spelling cannot be
 * found with another and SMS routing breaks (double country code).
 */

const ETHIOPIA_COUNTRY_CODE = '251';

/**
 * Collapse any Ethiopian mobile spelling to the 9-digit national number.
 * Unknown formats are returned digit-only so validation can reject them.
 */
export function normalizePhone(value: string): string {
  let digits = String(value ?? '').replace(/\D/g, '');
  if (digits.startsWith('00')) digits = digits.slice(2);
  if (digits.startsWith(ETHIOPIA_COUNTRY_CODE) && digits.length === 12) {
    digits = digits.slice(ETHIOPIA_COUNTRY_CODE.length);
  }
  if (digits.length === 10 && digits.startsWith('0')) {
    digits = digits.slice(1);
  }
  return digits;
}

function isValidEthiopianMobile(national: string): boolean {
  return /^[79]\d{8}$/.test(national);
}

/**
 * Convert any accepted spelling to E.164 (`+2519XXXXXXXX`).
 * Throws for numbers that are not valid Ethiopian mobiles so we never ask
 * the gateway to deliver to a malformed number.
 */
export function toE164Number(value: string): string {
  const national = normalizePhone(value);
  if (!isValidEthiopianMobile(national)) {
    throw new Error(`Not a valid Ethiopian mobile number: ${value}`);
  }
  return `+${ETHIOPIA_COUNTRY_CODE}${national}`;
}

/**
 * Every storage spelling this number may have been saved as, newest first.
 * Older builds stored the `251` prefix, so reads must tolerate both forms.
 */
export function phoneLookupVariants(value: string): string[] {
  const national = normalizePhone(value);
  const variants = [
    national,
    `${ETHIOPIA_COUNTRY_CODE}${national}`,
    `+${ETHIOPIA_COUNTRY_CODE}${national}`,
    `0${national}`,
  ];
  if (!variants.includes(value)) variants.push(value);
  return [...new Set(variants.filter((entry) => entry.length > 0))];
}
