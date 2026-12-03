const express = require('express');
const controller = require('../controllers/analytics.controller');
const { authMiddleware } = require('../middlewares/auth.middleware');
const asyncHandler = require('../utils/asyncHandler');

const router = express.Router();
router.use(authMiddleware);
router.get('/estudiante', asyncHandler(controller.student));
router.get('/admin', asyncHandler(controller.admin));

module.exports = router;
