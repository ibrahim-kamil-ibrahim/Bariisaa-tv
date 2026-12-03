import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate';
import { authLimiter, otpPerUserLimiter } from '../../middleware/rateLimiter';
import { validate } from '../../middleware/validate';
import * as controller from './parent-pin.controller';
import { setPinSchema, verifyCodeSchema, verifyPinSchema } from './parent-pin.validation';

const router: Router = Router();

router.get('/status', authenticate, controller.statusHandler);

router.post(
  '/verification/email/start',
  authenticate,
  otpPerUserLimiter,
  controller.sendEmailCodeHandler
);

router.post(
  '/verification/phone/start',
  authenticate,
  otpPerUserLimiter,
  controller.sendSmsCodeHandler
);

router.post(
  '/verification/code/verify',
  authenticate,
  authLimiter,
  validate(verifyCodeSchema),
  controller.verifyCodeHandler
);

router.post('/set', authenticate, authLimiter, validate(setPinSchema), controller.setPinHandler);

router.post('/reset', authenticate, authLimiter, validate(setPinSchema), controller.resetPinHandler);

router.post('/verify', authenticate, authLimiter, validate(verifyPinSchema), controller.verifyPinHandler);

export default router;
