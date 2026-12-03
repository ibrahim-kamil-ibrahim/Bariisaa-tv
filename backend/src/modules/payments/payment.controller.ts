import { Request, Response, NextFunction } from 'express';
import { AuthRequest } from '../../middleware/authenticate';
import { AppError } from '../../middleware/errorHandler';
import * as paymentService from './payment.service';
import { successResponse, paginatedResponse } from '../../utils/response';

export async function validateCoupon(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const { code, planId } = req.body;
    const result = await paymentService.validateCoupon(code, planId, req.userId!);
    successResponse(res, result, 'Coupon validated successfully');
  } catch (error) {
    next(error);
  }
}

export async function handleStripeWebhook(req: Request, res: Response, next: NextFunction) {
  try {
    const signature = req.headers['stripe-signature'] as string;
    const result = await paymentService.handleStripeWebhook(req.body, signature);
    successResponse(res, result, 'Webhook processed');
  } catch (error) {
    next(error);
  }
}

export async function handleChechepayWebhook(req: Request, res: Response, next: NextFunction) {
  try {
    const signature = req.headers['x-cheche-signature'] as string | undefined;
    const rawBody = (req as Request & { rawBody?: Buffer }).rawBody;
    if (!rawBody) {
      throw new AppError('Raw webhook body is unavailable', 400);
    }
    const result = await paymentService.handleChechepayWebhook(rawBody, signature);
    successResponse(res, result, 'Webhook processed');
  } catch (error) {
    next(error);
  }
}

/**
 * Hosted-checkout return page. This is a convenience page for the browser only:
 * it never changes payment or subscription state. The mobile app learns the
 * outcome through the signed webhook and the status endpoint.
 */
export async function chechepayReturn(req: Request, res: Response) {
  const txRef = String(req.query.tx_ref ?? '').replace(/[^A-Za-z0-9_-]/g, '').slice(0, 80);
  res.status(200).type('html').send(`<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Bariisaa TV — Payment received</title>
  <style>
    body { font-family: system-ui, -apple-system, Segoe UI, sans-serif; background:#FFF8EC; color:#12233F;
           display:flex; min-height:100vh; align-items:center; justify-content:center; margin:0; padding:24px; }
    .card { background:#fff; border-radius:24px; padding:32px; max-width:440px; text-align:center;
            box-shadow:0 10px 30px rgba(18,35,63,.12); }
    .badge { font-size:48px; }
    h1 { font-size:22px; margin:16px 0 8px; }
    p { color:#4A5568; line-height:1.5; margin:0 0 8px; }
    code { background:#F1F5F9; border-radius:6px; padding:2px 6px; font-size:12px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">✅</div>
    <h1>Payment received</h1>
    <p>Go back to the Bariisaa TV app — your subscription updates automatically once the payment is confirmed.</p>
    ${txRef ? `<p><code>${txRef}</code></p>` : ''}
    <p>You can close this browser tab.</p>
  </div>
</body>
</html>`);
}

export async function getPaymentStatus(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const result = await paymentService.getPaymentStatus(
      req.params.id as string,
      req.userId!
    );
    successResponse(res, result, 'Payment status retrieved');
  } catch (error) {
    next(error);
  }
}

export async function getPaymentHistory(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const page = parseInt(req.query.page as string) || 1;
    const limit = parseInt(req.query.limit as string) || 20;
    const result = await paymentService.getPaymentHistory(req.userId!, page, limit);
    paginatedResponse(res, result.payments, result.total, result.page, result.limit, 'Payment history retrieved');
  } catch (error) {
    next(error);
  }
}

export async function getPaymentById(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const payment = await paymentService.getPaymentById(req.params.id as string as string, req.userId!);
    successResponse(res, payment, 'Payment retrieved successfully');
  } catch (error) {
    next(error);
  }
}

export async function getAllPayments(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const page = parseInt(req.query.page as string) || 1;
    const limit = parseInt(req.query.limit as string) || 20;
    const status = req.query.status as string | undefined;
    const gateway = req.query.gateway as string | undefined;
    const result = await paymentService.getAllPayments(page, limit, status, gateway);
    paginatedResponse(res, result.payments, result.total, result.page, result.limit, 'Payments retrieved');
  } catch (error) {
    next(error);
  }
}

export async function refundPaymentHandler(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const { paymentId } = req.body;
    const result = await paymentService.refundPayment(paymentId);
    successResponse(res, result, result.message);
  } catch (error) {
    next(error);
  }
}

export async function approveManualPaymentHandler(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const { paymentId, note } = req.body;
    const result = await paymentService.approveManualPayment(paymentId, note);
    successResponse(res, result, result.message);
  } catch (error) {
    next(error);
  }
}

export async function rejectManualPaymentHandler(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const { paymentId, reason } = req.body;
    const result = await paymentService.rejectManualPayment(paymentId, reason);
    successResponse(res, result, result.message);
  } catch (error) {
    next(error);
  }
}

