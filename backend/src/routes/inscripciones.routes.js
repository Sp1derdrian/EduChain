const express = require('express');
const controller = require('../controllers/inscripciones.controller');
const { authMiddleware } = require('../middlewares/auth.middleware');
const { activityUpload } = require('../middlewares/activity-upload.middleware');
const asyncHandler = require('../utils/asyncHandler');

const router = express.Router();
router.use(authMiddleware);
router.post('/', asyncHandler(controller.create));
router.get('/mis-cursos', asyncHandler(controller.myCourses));
router.post('/:id/entregas', activityUpload, asyncHandler(controller.submitDelivery));

module.exports = router;
