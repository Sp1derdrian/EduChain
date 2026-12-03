const blockchainService = require('../services/blockchain.service');
const { Inscripcion, Estudiante } = require('../models');
const { registrarAuditoria } = require('../middlewares/audit.middleware');
const { HttpError } = require('../middlewares/error.middleware');

async function emit(req, res) {
  const enrollmentId = Number(req.params.inscripcionId);
  if (!Number.isInteger(enrollmentId) || enrollmentId < 1) {
    throw new HttpError(400, 'Identificador de inscripción inválido.');
  }
  const enrollment = await Inscripcion.findByPk(enrollmentId, {
    include: [{ model: Estudiante, as: 'estudiante' }]
  });
  if (!enrollment
    || !enrollment.estudiante
    || !req.user.estudiante
    || enrollment.estudiante.usuario_id !== req.user.id) {
    throw new HttpError(404, 'Inscripción no encontrada.');
  }
  const certificate = await blockchainService.emitirCertificado(enrollmentId);
  await registrarAuditoria(req, 'Emitir_Certificado', {
    recursoAfectado: 'CERTIFICADO',
    recursoId: certificate.id
  });
  res.status(201).json({ success: true, data: certificate });
}

async function mine(req, res) {
  if (!req.user.estudiante) throw new HttpError(403, 'Se requiere un perfil de estudiante.');
  const certificates = await blockchainService.listarCertificados(req.user.id);
  res.json({ success: true, data: certificates });
}

async function verify(req, res) {
  const result = await blockchainService.verificarCertificado(
    req.params.numeroCertificado,
    req.ip,
    req.get('user-agent')
  );
  await registrarAuditoria(req, 'Ver_Certificado', {
    recursoAfectado: 'CERTIFICADO',
    recursoId: result.encontrado ? result.certificado.id : null,
    detalles: {
      numero_certificado: req.params.numeroCertificado,
      encontrado: result.encontrado,
      valido: result.valido
    }
  });
  res.json({ success: true, data: result });
}

module.exports = { emit, mine, verify };
