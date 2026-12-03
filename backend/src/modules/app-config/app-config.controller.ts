import { Request, Response, NextFunction } from 'express';
import * as appConfigService from './app-config.service';
import { successResponse } from '../../utils/response';

/** PUBLIC — no authenticate(): the splash calls this on first open, pre-login. */
export async function getIntroVideo(_req: Request, res: Response, next: NextFunction) {
  try {
    const data = await appConfigService.getIntroVideo();
    successResponse(res, data, 'Intro video configuration');
  } catch (error) {
    next(error);
  }
}
