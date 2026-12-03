const express = require('express');
const controller = require('../controllers/certificados.controller');
const { authMiddleware } = require('../middlewares/auth.middleware');
const asyncHandler = require('../utils/asyncHandler');

const router = express.Router();
router.post('/emitir/:inscripcionId', authMiddleware, asyncHandler(controller.emit));
router.get('/mis-certificados', authMiddleware, asyncHandler(controller.mine));
router.get('/verificar/:numeroCertificado', asyncHandler(controller.verify));

module.exports = router;
