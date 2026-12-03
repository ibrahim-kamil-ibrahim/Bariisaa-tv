import { Router } from 'express';
import { authenticate } from '../../middleware/authenticate';
import { authLimiter } from '../../middleware/rateLimiter';
import { validate } from '../../middleware/validate';
import * as controller from './national-id.controller';
import { nationalIdCallbackSchema } from './parent-pin.validation';

const router: Router = Router();

router.get('/start', authenticate, authLimiter, controller.startHandler);

router.post(
  '/callback',
  authenticate,
  authLimiter,
  validate(nationalIdCallbackSchema),
  controller.callbackHandler
);

export default router;
