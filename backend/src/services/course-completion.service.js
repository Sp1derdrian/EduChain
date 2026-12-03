const { QueryTypes } = require('sequelize');
const { sequelize } = require('../models');

const PASSING_PERCENT = 60;
const PASSING_RATIO = PASSING_PERCENT / 100;

async function getEnrollmentCompletion(enrollmentId, courseId, transaction) {
  const rows = await sequelize.query(`
    SELECT
      COUNT(DISTINCT a.id)::int AS total_activities,
      COUNT(DISTINCT CASE
        WHEN e.estado = 'Calificado'
          AND e.puntaje_obtenido IS NOT NULL
          AND e.puntaje_obtenido >= a.puntaje_maximo * :passingRatio
        THEN a.id
      END)::int AS passed_activities
    FROM modulo m
    JOIN actividad a ON a.modulo_id = m.id
    LEFT JOIN LATERAL (
      SELECT e.estado, e.puntaje_obtenido
      FROM entrega_actividad e
      WHERE e.actividad_id = a.id
        AND e.inscripcion_id = :enrollmentId
      ORDER BY e.fecha_entrega DESC NULLS LAST, e.id DESC
      LIMIT 1
    ) e ON TRUE
    WHERE m.curso_id = :courseId
  `, {
    replacements: { enrollmentId, courseId, passingRatio: PASSING_RATIO },
    transaction,
    type: QueryTypes.SELECT
  });

  const total = Number(rows[0]?.total_activities || 0);
  const passed = Number(rows[0]?.passed_activities || 0);
  return {
    total,
    passed,
    progress: total ? Math.floor(passed * 100 / total) : 0,
    eligible: total > 0 && passed === total
  };
}

async function updateEnrollmentCompletion(enrollment, courseId, transaction) {
  const completion = await getEnrollmentCompletion(
    enrollment.id,
    courseId,
    transaction
  );
  const eligible = completion.eligible;
  await enrollment.update({
    progreso_porcentaje: completion.progress,
    estado: eligible ? 'Completado' : 'Activo',
    fecha_completado: eligible
      ? enrollment.fecha_completado || new Date().toISOString().slice(0, 10)
      : null
  }, { transaction });
  return completion;
}

module.exports = {
  getEnrollmentCompletion,
  updateEnrollmentCompletion,
  PASSING_PERCENT
};
