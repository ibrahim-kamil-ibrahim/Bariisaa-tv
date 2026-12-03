import { NextFunction, Response } from 'express';
import { AuthRequest } from '../../middleware/authenticate';
import { successResponse } from '../../utils/response';
import * as nationalIdService from './national-id.service';

export async function startHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const result = await nationalIdService.startNationalIdVerification(
      req.userId!
    );
    return successResponse(res, result, 'National ID verification started');
  } catch (error) {
    next(error);
  }
}

export async function callbackHandler(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const { code, state } = req.body as { code: string; state: string };
    const result = await nationalIdService.completeNationalIdVerification(
      req.userId!,
      code,
      state
    );
    return successResponse(res, result, 'Identity verified');
  } catch (error) {
    next(error);
  }
}
