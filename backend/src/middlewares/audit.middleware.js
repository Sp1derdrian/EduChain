const { AuditoriaSeguridad } = require('../models');

async function registrarAuditoria(req, accion, options) {
  const settings = options || {};
  return AuditoriaSeguridad.create({
    usuario_id: settings.usuarioId || (req.user && req.user.id) || null,
    accion,
    recurso_afectado: settings.recursoAfectado || null,
    recurso_id: settings.recursoId || null,
    ip_origen: req.ip ? req.ip.slice(0, 45) : null,
    agente_usuario: req.get('user-agent') || null,
    exito: settings.exito !== false,
    detalles: settings.detalles ? JSON.stringify(settings.detalles) : null
  });
}

function auditMiddleware(req, res, next) {
  req.audit = (accion, options) => registrarAuditoria(req, accion, options);
  next();
}

module.exports = { auditMiddleware, registrarAuditoria };
