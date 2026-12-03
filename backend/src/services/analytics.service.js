const { QueryTypes } = require('sequelize');
const { sequelize, Estudiante, Inscripcion, OfertaCurso, Curso } = require('../models');
const { HttpError } = require('../middlewares/error.middleware');

async function getStudentAnalytics(estudianteId) {
  const student = await Estudiante.findByPk(estudianteId);
  if (!student) throw new HttpError(404, 'Perfil de estudiante no encontrado.');

  const enrollments = await Inscripcion.findAll({
    where: { estudiante_id: estudianteId },
    include: [{ model: OfertaCurso, as: 'oferta', include: [{ model: Curso, as: 'curso' }] }],
    order: [['fecha_inscripcion', 'DESC']]
  });
  const courseProgress = enrollments.map((enrollment) => ({
    inscripcion_id: enrollment.id,
    curso: enrollment.oferta.curso.titulo,
    progreso_porcentaje: enrollment.progreso_porcentaje,
    calificacion_final: enrollment.calificacion_final,
    estado: enrollment.estado
  }));
  const hours = enrollments.reduce((total, enrollment) => {
    return total + (Number(enrollment.oferta.curso.duracion_horas || 0)
      * Number(enrollment.progreso_porcentaje || 0) / 100);
  }, 0);
  const grades = enrollments
    .filter((enrollment) => enrollment.calificacion_final !== null)
    .map((enrollment) => Number(enrollment.calificacion_final))
    .filter(Number.isFinite);
  const enrollmentIds = enrollments.map((enrollment) => enrollment.id);
  let pendingActivities = 0;

  if (enrollmentIds.length) {
    const rows = await sequelize.query(`
      SELECT COUNT(*)::int AS pendientes
      FROM inscripcion i
      JOIN oferta_curso o ON o.id = i.oferta_curso_id
      JOIN modulo m ON m.curso_id = o.curso_id
      JOIN actividad a ON a.modulo_id = m.id AND a.obligatoria = TRUE
      WHERE i.id IN (:enrollmentIds)
        AND NOT EXISTS (
          SELECT 1 FROM entrega_actividad e
          WHERE e.inscripcion_id = i.id AND e.actividad_id = a.id
            AND e.estado IN ('Entregado', 'Calificado')
        )
    `, { replacements: { enrollmentIds }, type: QueryTypes.SELECT });
    pendingActivities = rows[0].pendientes;
  }

  return {
    progreso_por_curso: courseProgress,
    horas_completadas: Number(hours.toFixed(2)),
    calificacion_promedio: grades.length
      ? Number((grades.reduce((sum, grade) => sum + grade, 0) / grades.length).toFixed(2))
      : null,
    actividades_pendientes: pendingActivities
  };
}

async function getAdminAnalytics() {
  const [income, completion, countries, languages, verifications] = await Promise.all([
    sequelize.query(`
      SELECT moneda, gateway, COALESCE(SUM(monto), 0)::numeric(14,2) AS ingresos,
        COUNT(*)::int AS transacciones
      FROM transaccion_pago
      WHERE estado = 'Completado'
      GROUP BY moneda, gateway ORDER BY moneda, gateway
    `, { type: QueryTypes.SELECT }),
    sequelize.query(`
      SELECT COUNT(*)::int AS total,
        COUNT(*) FILTER (WHERE estado = 'Completado' OR progreso_porcentaje = 100)::int AS completados
      FROM inscripcion
    `, { type: QueryTypes.SELECT }),
    sequelize.query(`
      SELECT p.nombre AS pais, COUNT(i.id)::int AS inscripciones
      FROM inscripcion i
      JOIN estudiante e ON e.id = i.estudiante_id
      JOIN usuario u ON u.id = e.usuario_id
      JOIN pais p ON p.id = u.pais_residencia_id
      GROUP BY p.id, p.nombre ORDER BY inscripciones DESC
    `, { type: QueryTypes.SELECT }),
    sequelize.query(`
      SELECT l.nombre AS idioma, COUNT(i.id)::int AS inscripciones
      FROM inscripcion i
      JOIN oferta_curso o ON o.id = i.oferta_curso_id
      JOIN idioma l ON l.id = o.idioma_oferta_id
      GROUP BY l.id, l.nombre ORDER BY inscripciones DESC
    `, { type: QueryTypes.SELECT }),
    sequelize.query(`
      SELECT COUNT(*)::int AS verificaciones,
        COUNT(*) FILTER (WHERE resultado_valido = TRUE)::int AS validas
      FROM verificacion_certificado
    `, { type: QueryTypes.SELECT })
  ]);
  const total = completion[0].total;
  return {
    ingresos_por_moneda_y_gateway: income,
    tasa_finalizacion: total ? Number((completion[0].completados * 100 / total).toFixed(2)) : 0,
    inscripciones_por_pais: countries,
    inscripciones_por_idioma: languages,
    verificaciones_certificados: verifications[0]
  };
}

module.exports = { getStudentAnalytics, getAdminAnalytics };
