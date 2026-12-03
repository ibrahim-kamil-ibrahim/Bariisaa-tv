import { Router } from 'express';
import * as paymentController from './payment.controller';
import { validate } from '../../middleware/validate';
import { validateCouponSchema } from './payment.validation';
import { authenticate } from '../../middleware/authenticate';
import { authorize } from '../../middleware/authorize';

const router: Router = Router();

router.post(
  '/validate-coupon',
  authenticate,
  validate(validateCouponSchema),
  paymentController.validateCoupon
);

router.post(
  '/webhooks/stripe',
  paymentController.handleStripeWebhook
);

// ChechePay: signed webhook + browser return page (neither activates anything
// by itself; activation requires server-to-server verification).
router.post('/webhooks/chechepay', paymentController.handleChechepayWebhook);
router.get('/chechepay/return', paymentController.chechepayReturn);

router.get('/admin/all', authenticate, authorize('payments:read'), paymentController.getAllPayments);
router.post('/admin/refund', authenticate, authorize('payments:update'), paymentController.refundPaymentHandler);
router.post('/admin/manual/approve', authenticate, authorize('payments:update'), paymentController.approveManualPaymentHandler);
router.post('/admin/manual/reject', authenticate, authorize('payments:update'), paymentController.rejectManualPaymentHandler);
router.get('/', authenticate, paymentController.getPaymentHistory);
router.get('/:id/status', authenticate, paymentController.getPaymentStatus);
router.get('/:id', authenticate, paymentController.getPaymentById);

export default router;
