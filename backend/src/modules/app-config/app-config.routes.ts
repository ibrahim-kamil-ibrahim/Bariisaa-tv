import { Router } from 'express';
import * as appConfigController from './app-config.controller';

const router: Router = Router();

// Public application configuration for the mobile app (pre-login).
router.get('/intro-video', appConfigController.getIntroVideo);

export default router;
