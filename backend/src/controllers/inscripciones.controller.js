const {
  sequelize,
  Estudiante,
  Inscripcion,
  OfertaCurso,
  Curso,
  Idioma,
  Modulo,
  Actividad,
  EntregaActividad
} = require('../models');
const paymentService = require('../services/payment.service');
const { registrarAuditoria } = require('../middlewares/audit.middleware');
const { HttpError } = require('../middlewares/error.middleware');
const {
  getEnrollmentCompletion,
  updateEnrollmentCompletion
} = require('../services/course-completion.service');
const {
  requestedLanguage,
  translateCourse
} = require('../services/course-i18n.service');

async function create(req, res) {
  if (!req.user.estudiante) throw new HttpError(403, 'Solo un estudiante puede inscribirse a cursos.');
  const offerId = Number(req.body.oferta_curso_id);
  if (!Number.isInteger(offerId) || offerId < 1) {
    throw new HttpError(400, 'oferta_curso_id debe ser un entero positivo.');
  }
  const paymentInput = req.body.pago || req.body;

  const result = await sequelize.transaction(async (transaction) => {
    const offer = await OfertaCurso.findByPk(offerId, {
      transaction,
      lock: transaction.LOCK.UPDATE,
    });
    if (!offer || !offer.activa) throw new HttpError(404, 'Oferta no encontrada o inactiva.');
    if (offer.capacidad_maxima !== null && offer.capacidad_maxima !== undefined
      && Number(offer.inscritos_actuales || 0) >= Number(offer.capacidad_maxima)) {
      throw new HttpError(409, 'La oferta no tiene cupos disponibles.');
    }

    const duplicate = await Inscripcion.findOne({
      where: { estudiante_id: req.user.estudiante.id, oferta_curso_id: offer.id },
      transaction
    });
    if (duplicate) {
      throw new HttpError(
        409,
        `Ya existe la inscripción ${duplicate.id} para esta oferta. No se generó otro cobro.`
      );
    }

    const enrollment = await Inscripcion.create({
      estudiante_id: req.user.estudiante.id,
      oferta_curso_id: offer.id,
      estado: 'Pendiente',
      precio_pagado: offer.precio,
      moneda_pagado: offer.moneda_precio,
      fecha_inicio_real: new Date().toISOString().slice(0, 10),
      progreso_porcentaje: 0,
      certificado_emitido: false
    }, { transaction });

    const payment = await paymentService.processPayment({
      ...paymentInput,
      inscripcion_id: enrollment.id,
      monto: offer.precio,
      moneda: offer.moneda_precio,
      gateway: paymentInput.gateway || 'Local'
    }, { transaction });
    await enrollment.update({ estado: 'Activo' }, { transaction });
    await offer.update({ inscritos_actuales: Number(offer.inscritos_actuales || 0) + 1 }, { transaction });
    return { enrollment, payment };
  });

  await registrarAuditoria(req, 'Inscripcion', {
    recursoAfectado: 'INSCRIPCION',
    recursoId: result.enrollment.id
  });
  await registrarAuditoria(req, 'Pago', {
    recursoAfectado: 'INSCRIPCION',
    recursoId: result.enrollment.id
  });
  res.status(201).json({
    success: true,
    data: {
      ...result.enrollment.toJSON(),
      transaccion_pago: result.payment.toJSON()
    }
  });
}

async function myCourses(req, res) {
  if (!req.user.estudiante) throw new HttpError(403, 'Se requiere un perfil de estudiante.');
  const enrollments = await Inscripcion.findAll({
    where: { estudiante_id: req.user.estudiante.id },
    include: [{
      model: OfertaCurso,
      as: 'oferta',
      include: [{
        model: Curso,
        as: 'curso',
        include: [{ model: Idioma, as: 'idiomaImparticion', attributes: ['codigo_iso'] }]
      }]
    }],
    order: [['fecha_inscripcion', 'DESC']]
  });
  const deliveries = enrollments.length
    ? await EntregaActividad.findAll({
      where: { inscripcion_id: enrollments.map((enrollment) => enrollment.id) },
      order: [['fecha_entrega', 'DESC'], ['id', 'DESC']]
    })
    : [];
  const deliveriesByEnrollment = new Map();
  for (const delivery of deliveries) {
    const enrollmentDeliveries = deliveriesByEnrollment.get(delivery.inscripcion_id) || [];
    enrollmentDeliveries.push(delivery.toJSON());
    deliveriesByEnrollment.set(delivery.inscripcion_id, enrollmentDeliveries);
  }
  const language = requestedLanguage(req);
  res.json({
    success: true,
    data: await Promise.all(enrollments.map(async (enrollment) => {
      const result = enrollment.toJSON();
      const courseId = result.oferta?.curso?.id;
      const completion = courseId
        ? await getEnrollmentCompletion(enrollment.id, courseId)
        : { progress: 0, eligible: false };
      result.progreso_porcentaje = completion.progress;
      result.certificado_elegible = completion.eligible;
      if (completion.eligible) {
        result.estado = 'Completado';
      } else if (result.estado === 'Completado') {
        result.estado = 'Activo';
        result.fecha_completado = null;
      }
      if (result.oferta?.curso) {
        result.oferta.curso = await translateCourse(result.oferta.curso, language);
      }
      result.entregas = deliveriesByEnrollment.get(enrollment.id) || [];
      return result;
    }))
  });
}

async function submitDelivery(req, res) {
  if (!req.user.estudiante) throw new HttpError(403, 'Se requiere un perfil de estudiante.');
  const enrollmentId = Number(req.params.id);
  const activityId = Number(req.body.actividad_id);
  if (!Number.isInteger(enrollmentId) || enrollmentId < 1
    || !Number.isInteger(activityId) || activityId < 1) {
    throw new HttpError(400, 'Identificadores de inscripción y actividad inválidos.');
  }
  const result = await sequelize.transaction(async (transaction) => {
    const enrollment = await Inscripcion.findByPk(enrollmentId, {
      transaction,
      lock: transaction.LOCK.UPDATE
    });
    if (!enrollment || enrollment.estudiante_id !== req.user.estudiante.id) {
      throw new HttpError(404, 'Inscripción no encontrada.');
    }
    const offer = await OfertaCurso.findByPk(enrollment.oferta_curso_id, { transaction });
    if (!offer) throw new HttpError(404, 'Oferta no encontrada.');
    const activity = await Actividad.findByPk(activityId, {
      transaction,
      include: [{ model: Modulo, as: 'modulo', where: { curso_id: offer.curso_id } }]
    });
    if (!activity) throw new HttpError(404, 'La actividad no pertenece al curso inscrito.');

    let delivery = await EntregaActividad.findOne({
      where: { inscripcion_id: enrollment.id, actividad_id: activity.id },
      transaction
    });
    const values = {
      respuesta_texto: req.body.respuesta_texto || null,
      archivo_url: req.file
        ? `/uploads/entregas/${encodeURIComponent(req.file.filename)}`
        : (req.body.archivo_url || null),
      estado: 'Entregado',
      fecha_entrega: new Date()
    };
    if (delivery) await delivery.update(values, { transaction });
    else {
      delivery = await EntregaActividad.create({
        inscripcion_id: enrollment.id,
        actividad_id: activity.id,
        ...values
      }, { transaction });
    }

    const completion = await updateEnrollmentCompletion(
      enrollment,
      offer.curso_id,
      transaction
    );
    return {
      entrega: delivery,
      progreso_porcentaje: completion.progress,
      certificado_elegible: completion.eligible
    };
  });
  await registrarAuditoria(req, 'Entrega_Actividad', {
    recursoAfectado: 'ENTREGA_ACTIVIDAD',
    recursoId: result.entrega.id
  });
  res.status(201).json({ success: true, data: result });
}

module.exports = { create, myCourses, submitDelivery };
