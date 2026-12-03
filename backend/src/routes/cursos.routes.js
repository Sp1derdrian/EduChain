const express = require('express');
const controller = require('../controllers/cursos.controller');
const { authMiddleware } = require('../middlewares/auth.middleware');
const { instructorMiddleware } = require('../middlewares/instructor.middleware');
const asyncHandler = require('../utils/asyncHandler');

const router = express.Router();
router.get(
  '/:id/editor',
  authMiddleware,
  instructorMiddleware,
  asyncHandler(controller.editor)
);
router.put(
  '/:id/completo',
  authMiddleware,
  instructorMiddleware,
  asyncHandler(controller.updateComplete)
);
router.post(
  '/completo',
  authMiddleware,
  instructorMiddleware,
  asyncHandler(controller.createComplete)
);
router.get('/', asyncHandler(controller.list));
router.get('/:id', asyncHandler(controller.detail));

module.exports = router;
