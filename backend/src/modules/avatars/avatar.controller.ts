import { Request, Response, NextFunction } from 'express';
import * as avatarService from './avatar.service';
import { successResponse } from '../../utils/response';
import { AppError } from '../../middleware/errorHandler';

export async function listAvatars(req: Request, res: Response, next: NextFunction) {
  try {
    const data = await avatarService.listAvatars(false);
    successResponse(res, data, 'Avatars retrieved');
  } catch (error) {
    next(error);
  }
}

export async function listAllAvatars(req: Request, res: Response, next: NextFunction) {
  try {
    const data = await avatarService.listAvatars(true);
    successResponse(res, data, 'Avatars retrieved');
  } catch (error) {
    next(error);
  }
}

export async function createAvatar(req: Request, res: Response, next: NextFunction) {
  try {
    const data = await avatarService.createAvatar(req.body);
    successResponse(res, data, 'Avatar created', 201);
  } catch (error) {
    next(error);
  }
}

export async function uploadAvatars(req: Request, res: Response, next: NextFunction) {
  try {
    const files = Array.isArray(req.files) ? (req.files as Express.Multer.File[]) : [];
    if (files.length === 0) {
      throw new AppError('No image files provided', 400);
    }

    const result = await avatarService.uploadAvatars(files);
    if (result.created.length === 0) {
      throw new AppError(result.failed[0]?.error || 'No images could be processed', 400);
    }

    successResponse(
      res,
      result,
      `${result.created.length} avatar${result.created.length === 1 ? '' : 's'} uploaded`,
      201
    );
  } catch (error) {
    next(error);
  }
}

export async function updateAvatar(req: Request, res: Response, next: NextFunction) {
  try {
    const data = await avatarService.updateAvatar(req.params.id as string, req.body);
    successResponse(res, data, 'Avatar updated');
  } catch (error) {
    next(error);
  }
}

export async function deleteAvatar(req: Request, res: Response, next: NextFunction) {
  try {
    const data = await avatarService.deleteAvatar(req.params.id as string);
    successResponse(res, data, 'Avatar deleted');
  } catch (error) {
    next(error);
  }
}
