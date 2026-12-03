import { Router } from 'express';
import * as avatarController from './avatar.controller';
import { validate } from '../../middleware/validate';
import { authenticate } from '../../middleware/authenticate';
import { authorize } from '../../middleware/authorize';
import { auditLog } from '../../middleware/auditLog';
import { uploadAvatarImages } from '../../middleware/upload';
import { createAvatarSchema, updateAvatarSchema } from './avatar.validation';

const router: Router = Router();

// Bulk image upload (single files or a whole folder selected in the admin UI).
router.post(
  '/upload',
  authenticate,
  authorize('media:create'),
  auditLog('upload', 'avatar'),
  uploadAvatarImages as any,
  avatarController.uploadAvatars
);

router.post(
  '/',
  authenticate,
  authorize('media:create'),
  auditLog('create', 'avatar'),
  validate(createAvatarSchema),
  avatarController.createAvatar
);
router.put(
  '/:id',
  authenticate,
  authorize('media:update'),
  auditLog('update', 'avatar'),
  validate(updateAvatarSchema),
  avatarController.updateAvatar
);
router.delete(
  '/:id',
  authenticate,
  authorize('media:delete'),
  auditLog('delete', 'avatar'),
  avatarController.deleteAvatar
);

// Admin listing (includes hidden avatars). Must stay above the public route.
router.get(
  '/admin',
  authenticate,
  authorize('media:read'),
  avatarController.listAllAvatars
);

// Public catalog used by the signup flow (active avatars only).
router.get('/', avatarController.listAvatars);

export default router;
