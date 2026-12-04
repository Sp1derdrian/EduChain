const express = require('express');
const controller = require('../controllers/auth.controller');
const { authMiddleware } = require('../middlewares/auth.middleware');
const asyncHandler = require('../utils/asyncHandler');

const router = express.Router();
router.post('/register', asyncHandler(controller.register));
router.post('/login', asyncHandler(controller.login));
router.post('/logout', authMiddleware, asyncHandler(controller.logout));
router.get('/me', authMiddleware, asyncHandler(controller.me));
router.patch('/me', authMiddleware, asyncHandler(controller.updateProfile));
router.patch('/idioma', authMiddleware, asyncHandler(controller.updateLanguage));

module.exports = router;
