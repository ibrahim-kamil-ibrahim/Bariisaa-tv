import { Router } from 'express';
import * as smsController from './sms.controller';
import { authenticate } from '../../middleware/authenticate';
import { authorize } from '../../middleware/authorize';
import { validate } from '../../middleware/validate';
import { smsTestLimiter } from '../../middleware/rateLimiter';
import { sendTestSmsSchema } from './sms.validation';

const router: Router = Router();

// Admin-only: this sends a real (billable) SMS.
router.post(
  '/test',
  authenticate,
  authorize('settings:update', 'notifications:create'),
  smsTestLimiter,
  validate(sendTestSmsSchema),
  smsController.sendTest
);

router.get(
  '/status',
  authenticate,
  authorize('settings:read', 'notifications:read'),
  smsController.status
);

export default router;
