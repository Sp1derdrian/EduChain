const {
  OfertaCurso,
  Curso,
  Institucion,
  Pais,
  Idioma,
  Modulo,
  Actividad,
  RecursoMultimedia,
  CursoAcuerdo,
  AcuerdoLegal
} = require('../models');
const { HttpError } = require('../middlewares/error.middleware');
const {
  requestedLanguage,
  translateCourse
} = require('../services/course-i18n.service');

async function list(req, res) {
  const where = { activa: true };
  if (req.query.pais_id !== undefined) where.pais_id = req.query.pais_id;
  if (req.query.idioma_id !== undefined) where.idioma_oferta_id = req.query.idioma_id;
  const cursoWhere = {};
  if (req.query.nivel !== undefined) cursoWhere.nivel = req.query.nivel;
  const offers = await OfertaCurso.findAll({
    where,
    include: [
      {
        model: Curso,
        as: 'curso',
        where: Object.keys(cursoWhere).length ? cursoWhere : undefined,
        required: true,
        include: [
          { model: Institucion, as: 'institucion' },
          { model: Idioma, as: 'idiomaImparticion', attributes: ['codigo_iso'] }
        ]
      },
      { model: Pais, as: 'pais' },
      { model: Idioma, as: 'idiomaOferta' }
    ],
    order: [['fecha_inicio', 'ASC'], ['id', 'ASC']]
  });
  const data = await Promise.all(offers.map(async (offer) => {
    const result = offer.toJSON();
    result.curso = await translateCourse(result.curso, requestedLanguage(req));
    return result;
  }));
  res.json({ success: true, data });
}

async function detail(req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id < 1) throw new HttpError(400, 'Identificador de oferta inválido.');
  const offer = await OfertaCurso.findByPk(id, {
    include: [
      { model: Pais, as: 'pais' },
      { model: Idioma, as: 'idiomaOferta' },
      {
        model: Curso,
        as: 'curso',
        include: [
          { model: Institucion, as: 'institucion', include: [{ model: Pais, as: 'pais' }] },
          { model: Idioma, as: 'idiomaImparticion', attributes: ['codigo_iso'] },
          {
            model: Modulo,
            as: 'modulos',
            separate: true,
            order: [['orden', 'ASC']],
            include: [{
              model: Actividad,
              as: 'actividades',
              separate: true,
              order: [['orden', 'ASC']],
              include: [{
                model: RecursoMultimedia,
                as: 'recursos',
                attributes: ['id', 'titulo', 'descripcion', 'tipo', 'url', 'formato', 'orden'],
                separate: true,
                order: [['orden', 'ASC']]
              }]
            }]
          },
          {
            model: CursoAcuerdo,
            as: 'acuerdosVinculados',
            where: { vigente: true },
            required: false,
            include: [{ model: AcuerdoLegal, as: 'acuerdoLegal' }]
          }
        ]
      }
    ]
  });
  if (!offer) throw new HttpError(404, 'Oferta no encontrada.');
  const data = offer.toJSON();
  data.curso = await translateCourse(data.curso, requestedLanguage(req));
  res.json({ success: true, data });
}

module.exports = { list, detail };
