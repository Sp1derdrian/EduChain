const express = require('express');
const controller = require('../controllers/catalogos.controller');
const asyncHandler = require('../utils/asyncHandler');

const router = express.Router();
router.get('/idiomas', asyncHandler(controller.languages));
router.get('/paises', asyncHandler(controller.countries));
router.get('/instituciones', asyncHandler(controller.institutions));

module.exports = router;
