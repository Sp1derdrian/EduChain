const { Idioma } = require('../models');
const authService = require('../services/auth.service');
const { HttpError } = require('../middlewares/error.middleware');

async function register(req, res) {
  const usuario = await authService.register(req.body, req);
  res.status(201).json({ success: true, data: { usuario } });
}

async function login(req, res) {
  const data = await authService.login(req.body, req);
  res.json({ success: true, data });
}

async function logout(req, res) {
  const data = await authService.logout(req.user.id, req.authToken, req);
  res.json({ success: true, data });
}

function me(req, res) {
  res.json({ success: true, data: { usuario: authService.safeUser(req.user) } });
}

async function updateProfile(req, res) {
  const usuario = await authService.updateProfile(req.user, req.body);
  res.json({ success: true, data: { usuario } });
}

async function updateLanguage(req, res) {
  const languageId = Number(req.body.idioma_preferido_id);
  if (!Number.isInteger(languageId) || languageId < 1) {
    throw new HttpError(400, 'idioma_preferido_id debe ser un entero positivo.');
  }
  const language = await Idioma.findByPk(languageId);
  if (!language) throw new HttpError(404, 'Idioma no encontrado.');
  await req.user.update({ idioma_preferido_id: language.id });
  res.json({ success: true, data: { idioma_preferido_id: language.id } });
}

module.exports = { register, login, logout, me, updateProfile, updateLanguage };
