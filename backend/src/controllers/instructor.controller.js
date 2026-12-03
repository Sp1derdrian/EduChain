const { QueryTypes, literal } = require('sequelize');
const {
  sequelize,
  EntregaActividad,
  Inscripcion,
  Estudiante,
  Usuario,
  Actividad,
  Modulo,
  Curso,
  OfertaCurso
} = require('../models');
const { HttpError } = require('../middlewares/error.middleware');
const {
  updateEnrollmentCompletion
} = require('../services/course-completion.service');

async function listDeliveries(req, res) {
  const deliveries = await EntregaActividad.findAll({
    include: [
      {
        model: Inscripcion,
        as: 'inscripcion',
        attributes: ['id'],
        include: [{
          model: Estudiante,
          as: 'estudiante',
          attributes: ['id', 'matricula'],
          include: [{
            model: Usuario,
            as: 'usuario',
            attributes: ['nombre', 'apellido', 'email']
          }]
        }]
      },
      {
        model: Actividad,
        as: 'actividad',
        attributes: ['id', 'titulo', 'puntaje_maximo', 'tipo'],
        include: [{
          model: Modulo,
          as: 'modulo',
          attributes: ['id', 'titulo'],
          include: [{
            model: Curso,
            as: 'curso',
            attributes: ['id', 'titulo']
          }]
        }]
      }
    ],
    order: [
      [literal(`CASE WHEN "ENTREGA_ACTIVIDAD"."estado" = 'Entregado' THEN 0 ELSE 1 END`), 'ASC'],
      ['fecha_entrega', 'DESC']
    ]
  });

  res.json({
    success: true,
    data: deliveries.map((delivery) => {
      const value = delivery.toJSON();
      const user = value.inscripcion?.estudiante?.usuario || {};
      const student = value.inscripcion?.estudiante || {};
      const activity = value.actividad || {};
      const module = activity.modulo || {};
      const course = module.curso || {};
      return {
        id: value.id,
        estudiante: {
          id: student.id,
          nombre: user.nombre || '',
          apellido: user.apellido || '',
          email: user.email || '',
          matricula: student.matricula || ''
        },
        curso: { id: course.id, titulo: course.titulo || '' },
        modulo: { id: module.id, titulo: module.titulo || '' },
        actividad: {
          id: activity.id,
          titulo: activity.titulo || '',
          puntaje_maximo: activity.puntaje_maximo,
          tipo: activity.tipo || ''
        },
        respuesta_texto: value.respuesta_texto,
        archivo_url: value.archivo_url,
        estado: value.estado,
        fecha_entrega: value.fecha_entrega,
        puntaje_obtenido: value.puntaje_obtenido,
        retroalimentacion: value.retroalimentacion,
        fecha_calificacion: value.fecha_calificacion
      };
    })
  });
}

async function gradeDelivery(req, res) {
  const deliveryId = Number(req.params.id);
  if (!Number.isSafeInteger(deliveryId) || deliveryId < 1) {
    throw new HttpError(400, 'El identificador de entrega no es válido.');
  }

  const body = req.body;
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(400, 'El cuerpo debe incluir puntaje_obtenido.');
  }
  const rawScore = body.puntaje_obtenido;
  const score = typeof rawScore === 'string' && rawScore.trim() !== ''
    ? Number(rawScore)
    : rawScore;
  if (typeof score !== 'number' || !Number.isFinite(score) || score < 0) {
    throw new HttpError(400, 'puntaje_obtenido debe ser un número igual o mayor que cero.');
  }
  if (body.retroalimentacion !== undefined
    && body.retroalimentacion !== null
    && typeof body.retroalimentacion !== 'string') {
    throw new HttpError(400, 'retroalimentacion debe ser texto.');
  }

  const result = await sequelize.transaction(async (transaction) => {
    const deliveryReference = await EntregaActividad.findByPk(deliveryId, { transaction });
    if (!deliveryReference) throw new HttpError(404, 'Entrega no encontrada.');

    const enrollment = await Inscripcion.findByPk(deliveryReference.inscripcion_id, {
      transaction,
      lock: transaction.LOCK.UPDATE
    });
    if (!enrollment) throw new HttpError(404, 'Inscripción no encontrada.');

    const delivery = await EntregaActividad.findByPk(deliveryId, {
      transaction,
      lock: transaction.LOCK.UPDATE
    });
    if (!delivery) throw new HttpError(404, 'Entrega no encontrada.');

    const activity = await Actividad.findByPk(delivery.actividad_id, { transaction });
    if (!activity) throw new HttpError(404, 'Actividad no encontrada.');
    const maximumScore = Number(activity.puntaje_maximo);
    if (!Number.isFinite(maximumScore) || maximumScore < 0) {
      throw new HttpError(400, 'La actividad no tiene un puntaje máximo válido.');
    }
    if (score > maximumScore) {
      throw new HttpError(400, `El puntaje no puede superar ${maximumScore}.`);
    }

    const feedback = body.retroalimentacion == null
      ? null
      : body.retroalimentacion.trim() || null;
    await delivery.update({
      puntaje_obtenido: score,
      retroalimentacion: feedback,
      estado: 'Calificado',
      fecha_calificacion: new Date(),
      calificado_por: req.user.id
    }, { transaction });

    const averages = await sequelize.query(`
      SELECT AVG(e.puntaje_obtenido)::numeric AS promedio
      FROM entrega_actividad e
      WHERE e.inscripcion_id = :enrollmentId
        AND e.estado = 'Calificado'
        AND e.puntaje_obtenido IS NOT NULL
    `, {
      replacements: { enrollmentId: enrollment.id },
      transaction,
      type: QueryTypes.SELECT
    });
    const average = averages[0]?.promedio;
    await enrollment.update({
      calificacion_final: average == null ? null : Number(Number(average).toFixed(2))
    }, { transaction });
    const offer = await OfertaCurso.findByPk(enrollment.oferta_curso_id, {
      transaction,
      attributes: ['id', 'curso_id']
    });
    if (!offer) throw new HttpError(404, 'Oferta del curso no encontrada.');
    const completion = await updateEnrollmentCompletion(
      enrollment,
      offer.curso_id,
      transaction
    );

    return {
      entrega: delivery.toJSON(),
      calificacion_final: average == null ? null : Number(Number(average).toFixed(2)),
      progreso_porcentaje: completion.progress,
      certificado_elegible: completion.eligible
    };
  });

  res.json({ success: true, data: result });
}

module.exports = { listDeliveries, gradeDelivery };
