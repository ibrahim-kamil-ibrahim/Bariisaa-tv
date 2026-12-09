/**
 * SMS delivery smoke test (GeezSMS).
 *
 * Usage (from backend/):
 *   npm run sms:test -- 0980030903
 *
 * Prints the configured provider (token masked), the normalized recipient and
 * the exact GeezSMS outcome. Safe to run in any environment: it never touches
 * the database and it refuses to run when SMS is disabled.
 */
import { env } from '../src/config/environment';
import {
  isSmsConfigured,
  normalizeGeezPhone,
  sendSms,
} from '../src/utils/sms';

async function main(): Promise<void> {
  const raw = process.argv[2];
  if (!raw) {
    console.error('Usage: npm run sms:test -- <phone>');
    console.error('Example: npm run sms:test -- 0980030903');
    process.exit(1);
  }

  const normalized = normalizeGeezPhone(raw);
  const token = env.GEEZSMS_TOKEN ?? '';

  console.log('Endpoint     : https://api.geezsms.com/api/v1/sms/send (GET)');
  console.log('SMS_ENABLED  :', env.SMS_ENABLED);
  console.log('Provider     : geezsms');
  console.log('Sender       :', env.GEEZSMS_SENDER || '(missing)');
  console.log('Shortcode ID :', env.GEEZSMS_SHORTCODE_ID || '(none)');
  console.log(
    'Token        :',
    token ? `(set, ${token.length} chars, hidden)` : '(missing)'
  );
  console.log('Configured   :', isSmsConfigured());
  console.log('Recipient    :', normalized ?? `INVALID (${raw})`);
  console.log('');

  if (!normalized) {
    console.error('FAILED: recipient is not a valid Ethiopian mobile number.');
    process.exit(1);
  }

  const result = await sendSms(
    raw,
    'Naik test SMS: if you received this, SMS delivery is working.'
  );

  console.log(
    'Result       :',
    JSON.stringify(
      {
        sent: result.sent,
        skipped: result.skipped,
        phone: result.phone,
        chunks: result.chunks,
        reason: result.reason,
      },
      null,
      2
    )
  );

  if (!result.sent) {
    console.error(`FAILED: SMS skipped (${result.reason}).`);
    process.exit(2);
  }
  console.log('SUCCESS: GeezSMS accepted the message.');
}

main().catch((error: unknown) => {
  const message = error instanceof Error ? error.message : String(error);
  console.error('FAILED:', message);
  process.exit(1);
});
