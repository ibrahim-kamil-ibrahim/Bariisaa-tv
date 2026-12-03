import { NextFunction, Response } from 'express';
import { AuthRequest } from '../../middleware/authenticate';
import { successResponse } from '../../utils/response';
import * as parentPinService from './parent-pin.service';

export async function statusHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const status = await parentPinService.getStatus(req.userId!);
    return successResponse(res, status);
  } catch (error) {
    next(error);
  }
}

export async function sendEmailCodeHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const result = await parentPinService.startCodeVerification(
      req.userId!,
      'email'
    );
    return successResponse(res, result, 'Email code sent');
  } catch (error) {
    next(error);
  }
}

export async function sendSmsCodeHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const result = await parentPinService.startCodeVerification(
      req.userId!,
      'sms'
    );
    return successResponse(res, result, 'SMS code sent');
  } catch (error) {
    next(error);
  }
}

export async function verifyCodeHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const { channel, code } = req.body as {
      channel: 'email' | 'sms';
      code: string;
    };
    const result = await parentPinService.verifyCode(
      req.userId!,
      channel,
      code
    );
    return successResponse(res, result, 'Identity verified');
  } catch (error) {
    next(error);
  }
}

export async function setPinHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const { pin, verificationToken } = req.body as {
      pin: string;
      verificationToken: string;
    };
    await parentPinService.setPin(
      req.userId!,
      pin,
      verificationToken,
      'set'
    );
    return successResponse(res, { pinSet: true }, 'Parent PIN set');
  } catch (error) {
    next(error);
  }
}

export async function resetPinHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const { pin, verificationToken } = req.body as {
      pin: string;
      verificationToken: string;
    };
    await parentPinService.setPin(
      req.userId!,
      pin,
      verificationToken,
      'reset'
    );
    return successResponse(res, { pinSet: true }, 'Parent PIN updated');
  } catch (error) {
    next(error);
  }
}

export async function verifyPinHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const { pin } = req.body as { pin: string };
    const valid = await parentPinService.verifyPin(req.userId!, pin);
    if (!valid) {
      return res.status(400).json({
        success: false,
        message: 'That PIN is not correct.',
      });
    }
    return successResponse(res, { valid: true });
  } catch (error) {
    next(error);
  }
}
