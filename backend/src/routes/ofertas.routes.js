const express = require('express');
const controller = require('../controllers/ofertas.controller');
const asyncHandler = require('../utils/asyncHandler');

const router = express.Router();
router.get('/', asyncHandler(controller.list));
router.get('/:id', asyncHandler(controller.detail));

module.exports = router;
