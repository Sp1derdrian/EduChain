const { Idioma, Pais, Institucion } = require('../models');

async function languages(req, res) {
  const data = await Idioma.findAll({ order: [['nombre', 'ASC']] });
  res.json({ success: true, data });
}

async function countries(req, res) {
  const data = await Pais.findAll({ order: [['nombre', 'ASC']] });
  res.json({ success: true, data });
}

async function institutions(req, res) {
  const data = await Institucion.findAll({
    where: { activa: true },
    attributes: ['id', 'nombre', 'pais_id'],
    order: [['nombre', 'ASC']]
  });
  res.json({ success: true, data });
}

module.exports = { languages, countries, institutions };
