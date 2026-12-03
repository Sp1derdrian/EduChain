const crypto = require('crypto');
const {
  sequelize,
  Certificado,
  Inscripcion,
  Estudiante,
  Usuario,
  OfertaCurso,
  Curso,
  Institucion,
  VerificacionCertificado
} = require('../models');
const { HttpError } = require('../middlewares/error.middleware');
const {
  updateEnrollmentCompletion,
  PASSING_PERCENT
} = require('./course-completion.service');

function signingSecret() {
  const secret = process.env.BLOCKCHAIN_SIGNING_SECRET;
  if (!secret) throw new Error('BLOCKCHAIN_SIGNING_SECRET no está configurado.');
  return secret;
}

function association(instance, name) {
  if (!instance) return undefined;
  return typeof instance.getDataValue === 'function'
    ? instance.getDataValue(name)
    : instance[name];
}

function canonicalPayload(enrollment, issueDate) {
  const student = association(enrollment, 'estudiante');
  const user = association(student, 'usuario');
  const offer = association(enrollment, 'oferta');
  const course = association(offer, 'curso');
  const institution = association(course, 'institucion');
  if (!student || !user || !course || !institution) {
    throw new HttpError(
      409,
      'No se puede emitir el certificado: faltan datos del estudiante, curso o institución.'
    );
  }
  return JSON.stringify({
    estudiante: { id: student.id, nombre: `${user.nombre} ${user.apellido}` },
    curso: { id: course.id, titulo: course.titulo },
    institucion: { id: institution.id, nombre: institution.nombre },
    fecha_emision: issueDate,
    calificacion: enrollment.calificacion_final === null ? null : String(enrollment.calificacion_final)
  });
}

function sha256(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function signatureFor(hash) {
  return crypto.createHmac('sha256', signingSecret()).update(hash).digest('hex');
}

function transactionIdFor(hash, timestamp, signature) {
  return `local_${sha256(`${hash}:${timestamp}:${signature}`)}`;
}

function secureEqual(left, right) {
  const a = Buffer.from(String(left || ''), 'utf8');
  const b = Buffer.from(String(right || ''), 'utf8');
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

async function loadEnrollment(id, transaction) {
  const enrollment = await Inscripcion.findByPk(id, {
    transaction,
    lock: transaction ? transaction.LOCK.UPDATE : undefined
  });
  if (!enrollment) return null;

  const student = await Estudiante.findByPk(enrollment.estudiante_id, {
    transaction,
    include: [{ model: Usuario, as: 'usuario', required: true }]
  });
  const offer = await OfertaCurso.findByPk(enrollment.oferta_curso_id, {
    transaction,
    include: [{
      model: Curso,
      as: 'curso',
      required: true,
      include: [{ model: Institucion, as: 'institucion', required: true }]
    }]
  });
  enrollment.setDataValue('estudiante', student);
  enrollment.setDataValue('oferta', offer);
  return enrollment;
}

async function emitirCertificado(inscripcionId) {
  return sequelize.transaction(async (transaction) => {
    const enrollment = await loadEnrollment(inscripcionId, transaction);
    if (!enrollment) throw new HttpError(404, 'Inscripción no encontrada.');
    const student = association(enrollment, 'estudiante');
    const offer = association(enrollment, 'oferta');
    const course = association(offer, 'curso');
    const institution = association(course, 'institucion');
    if (!student || !association(student, 'usuario') || !course || !institution) {
      throw new HttpError(409, 'No se encontraron los datos del estudiante, curso e institución para emitir el certificado.');
    }
    const completion = await updateEnrollmentCompletion(
      enrollment,
      course.id,
      transaction
    );
    if (!completion.eligible) {
      throw new HttpError(
        409,
        `Todas las actividades deben estar calificadas con al menos ${PASSING_PERCENT}% para emitir el certificado.`
      );
    }
    const existing = await Certificado.findOne({
      where: { inscripcion_id: enrollment.id },
      transaction
    });
    if (existing) return existing;

    const issueDate = new Date().toISOString().slice(0, 10);
    const hash = sha256(canonicalPayload(enrollment, issueDate));
    const signature = signatureFor(hash);
    const timestamp = new Date();
    const certificateNumber = `EDU-${crypto.randomBytes(8).toString('hex').toUpperCase()}`;
    const network = ['Ethereum', 'Hyperledger'].includes(process.env.BLOCKCHAIN_NETWORK)
      ? process.env.BLOCKCHAIN_NETWORK
      : 'Hyperledger';
    const verificationUrl = (process.env.CERTIFICATE_VERIFY_BASE_URL || 'http://localhost:3000/api/certificados/verificar')
      .replace(/\/+$/, '');
    const certificate = await Certificado.create({
      inscripcion_id: enrollment.id,
      numero_certificado: certificateNumber,
      hash_sha256: hash,
      hash_algoritmo: 'SHA-256',
      blockchain_tx_id: transactionIdFor(hash, timestamp.toISOString(), signature),
      blockchain_red: network,
      timestamp_blockchain: timestamp,
      documento_url: `${verificationUrl}/${encodeURIComponent(certificateNumber)}`,
      firma_digital: signature,
      autoridad_firmante: institution.nombre,
      fecha_emision: issueDate,
      estado: 'Activo',
      qr_code_data: `${verificationUrl}/${encodeURIComponent(certificateNumber)}`,
      verificado_publicamente: true
    }, { transaction });

    await enrollment.update({ certificado_emitido: true }, { transaction });
    return certificate;
  });
}

async function verificarCertificado(numeroCertificado, ip, userAgent) {
  const certificate = await Certificado.findOne({
    where: { numero_certificado: numeroCertificado },
    include: [{
      model: Inscripcion,
      as: 'inscripcion',
      include: [
        { model: Estudiante, as: 'estudiante', include: [{ model: Usuario, as: 'usuario' }] },
        { model: OfertaCurso, as: 'oferta', include: [{
          model: Curso,
          as: 'curso',
          include: [{ model: Institucion, as: 'institucion' }]
        }] }
      ]
    }]
  });
  if (!certificate) return { encontrado: false, valido: false };

  const blockTimestamp = certificate.timestamp_blockchain
    ? new Date(certificate.timestamp_blockchain)
    : null;
  let valid = false;
  if (blockTimestamp && Number.isFinite(blockTimestamp.getTime())) {
    const expectedHash = sha256(canonicalPayload(certificate.inscripcion, certificate.fecha_emision));
    const expectedSignature = signatureFor(expectedHash);
    const expectedTxId = transactionIdFor(expectedHash, blockTimestamp.toISOString(), expectedSignature);
    valid = certificate.estado === 'Activo'
      && secureEqual(certificate.hash_sha256, expectedHash)
      && secureEqual(certificate.firma_digital, expectedSignature)
      && secureEqual(certificate.blockchain_tx_id, expectedTxId);
  }

  await VerificacionCertificado.create({
    certificado_id: certificate.id,
    ip_verificador: ip ? String(ip).slice(0, 45) : null,
    agente_usuario: userAgent || null,
    resultado_valido: valid,
    metodo_verificacion: 'Blockchain'
  });
  return {
    encontrado: true,
    valido: valid,
    certificado: {
      id: certificate.id,
      numero_certificado: certificate.numero_certificado,
      hash_sha256: certificate.hash_sha256,
      blockchain_tx_id: certificate.blockchain_tx_id,
      blockchain_red: certificate.blockchain_red,
      timestamp_blockchain: certificate.timestamp_blockchain,
      fecha_emision: certificate.fecha_emision,
      estado: certificate.estado
    }
  };
}

async function listarCertificados(usuarioId) {
  return Certificado.findAll({
    include: [{
      model: Inscripcion,
      as: 'inscripcion',
      required: true,
      include: [
        { model: Estudiante, as: 'estudiante', where: { usuario_id: usuarioId }, required: true },
        { model: OfertaCurso, as: 'oferta', include: [{
          model: Curso,
          as: 'curso',
          include: [{ model: Institucion, as: 'institucion' }]
        }] }
      ]
    }],
    order: [['fecha_emision', 'DESC']]
  });
}

module.exports = {
  emitirCertificado,
  verificarCertificado,
  listarCertificados,
  canonicalPayload,
  sha256
};
