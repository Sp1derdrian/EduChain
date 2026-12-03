const analyticsService = require('../services/analytics.service');
const { HttpError } = require('../middlewares/error.middleware');

async function student(req, res) {
  if (!req.user.estudiante) throw new HttpError(403, 'Se requiere un perfil de estudiante.');
  const data = await analyticsService.getStudentAnalytics(req.user.estudiante.id);
  res.json({ success: true, data });
}

async function admin(req, res) {
  if (!req.user.instructor) throw new HttpError(403, 'Se requiere un perfil de instructor o administrador.');
  const data = await analyticsService.getAdminAnalytics();
  res.json({ success: true, data });
}

module.exports = { student, admin };
