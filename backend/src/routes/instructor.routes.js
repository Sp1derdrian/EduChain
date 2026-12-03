const express = require('express');
const controller = require('../controllers/instructor.controller');
const { authMiddleware } = require('../middlewares/auth.middleware');
const { instructorMiddleware } = require('../middlewares/instructor.middleware');
const asyncHandler = require('../utils/asyncHandler');

const router = express.Router();
router.use(authMiddleware, instructorMiddleware);
router.get('/entregas', asyncHandler(controller.listDeliveries));
router.patch('/entregas/:id/calificar', asyncHandler(controller.gradeDelivery));

module.exports = router;
