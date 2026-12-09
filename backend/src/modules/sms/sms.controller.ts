import { Response, NextFunction } from 'express';
import { AuthRequest } from '../../middleware/authenticate';
import { errorResponse, successResponse } from '../../utils/response';
import { env } from '../../config/environment';
import { isSmsConfigured, sendSms, SmsError } from '../../utils/sms';

const DEFAULT_TEST_MESSAGE =
  'Naik test SMS: if you received this, SMS delivery is working.';

/**
 * POST /api/v1/sms/test
 *
 * Admin-only smoke test for the configured gateway. Never returns the token.
 */
export async function sendTest(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const result = await sendSms(
      req.body.phone as string,
      (req.body.message as string | undefined) ?? DEFAULT_TEST_MESSAGE
    );

    if (result.skipped) {
      return errorResponse(res, `SMS skipped: ${result.reason}`, 503);
    }

    return successResponse(
      res,
      {
        provider: result.provider,
        phone: result.phone,
        chunks: result.chunks,
      },
      'Test SMS accepted by GeezSMS'
    );
  } catch (error) {
    if (error instanceof SmsError) {
      // The full message is safe here (admin-only endpoint, no token included)
      // and helps diagnose "Invalid sender", "Insufficient balance", etc.
      return errorResponse(res, error.message, error.statusCode);
    }
    return next(error);
  }
}

/** GET /api/v1/sms/status — admin-only provider readiness (no secrets). */
export function status(_req: AuthRequest, res: Response) {
  return successResponse(
    res,
    {
      provider: 'geezsms',
      enabled: env.SMS_ENABLED === 'true',
      configured: isSmsConfigured(),
      sender: env.GEEZSMS_SENDER || null,
      shortcodeConfigured: Boolean(env.GEEZSMS_SHORTCODE_ID),
    },
    'SMS status'
  );
}
