const {
  sequelize,
  Curso,
  Idioma,
  Institucion,
  Pais,
  OfertaCurso,
  Modulo,
  Actividad,
  RecursoMultimedia,
  EvaluacionFinal,
  EntregaActividad
} = require('../models');
const { HttpError } = require('../middlewares/error.middleware');
const {
  requestedLanguage,
  translateCourse,
  translateCourses,
  courseTextFingerprint,
  invalidateCourseTranslations
} = require('../services/course-i18n.service');

const activityTypes = new Set(['Cuestionario', 'Tarea', 'Foro', 'Proyecto', 'Examen']);
const resourceTypes = new Set(['Video', 'Audio', 'Imagen', 'Documento', 'Enlace']);
const levels = new Set(['Básico', 'Intermedio', 'Avanzado']);

function requiredText(value, field, maxLength) {
  if (typeof value !== 'string' || !value.trim() || value.trim().length > maxLength) {
    throw new HttpError(400, `${field} es obligatorio y debe tener hasta ${maxLength} caracteres.`);
  }
  return value.trim();
}

function optionalText(value, field, maxLength) {
  if (value === undefined || value === null || value === '') return null;
  if (typeof value !== 'string') throw new HttpError(400, `${field} debe ser texto.`);
  const text = value.trim();
  if (maxLength && text.length > maxLength) {
    throw new HttpError(400, `${field} debe tener hasta ${maxLength} caracteres.`);
  }
  return text || null;
}

function requiredId(value, field) {
  const parsed = Number(value);
  if (!Number.isSafeInteger(parsed) || parsed < 1) {
    throw new HttpError(400, `${field} debe ser un identificador entero positivo.`);
  }
  return parsed;
}

function optionalId(value, field) {
  return value === undefined || value === null || value === ''
    ? null
    : requiredId(value, field);
}

function optionalInteger(value, field, fallback = null) {
  if (value === undefined || value === null || value === '') return fallback;
  const parsed = Number(value);
  if (!Number.isSafeInteger(parsed) || parsed < 0) {
    throw new HttpError(400, `${field} debe ser un entero igual o mayor que cero.`);
  }
  return parsed;
}

function requiredBoolean(value, field) {
  if (typeof value !== 'boolean') {
    throw new HttpError(400, `${field} debe ser verdadero o falso.`);
  }
  return value;
}

function optionalDate(value, field) {
  if (value === undefined || value === null || value === '') return null;
  const parsedDate = typeof value === 'string'
    ? new Date(`${value}T00:00:00Z`)
    : null;
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)
    || !parsedDate || !Number.isFinite(parsedDate.getTime())
    || parsedDate.toISOString().slice(0, 10) !== value) {
    throw new HttpError(400, `${field} debe tener formato YYYY-MM-DD.`);
  }
  return value;
}

function optionalYoutubeUrl(value) {
  const url = optionalText(value, 'youtube_url');
  if (!url) return null;
  let parsed;
  try {
    parsed = new URL(url);
  } catch (error) {
    throw new HttpError(400, 'youtube_url debe ser una URL válida de YouTube.');
  }
  const hostname = parsed.hostname.toLowerCase();
  if (parsed.protocol !== 'https:'
    || !(hostname === 'youtu.be' || hostname === 'youtube.com'
      || hostname.endsWith('.youtube.com'))) {
    throw new HttpError(400, 'youtube_url debe pertenecer a YouTube y usar HTTPS.');
  }
  return parsed.toString();
}

const courseContentIncludes = [
  { model: Idioma, as: 'idiomaImparticion', attributes: ['codigo_iso'] },
  { model: Institucion, as: 'institucion', include: [{ model: Pais, as: 'pais' }] },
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
        separate: true,
        order: [['orden', 'ASC']]
      }]
    }]
  },
  {
    model: EvaluacionFinal,
    as: 'evaluacionesFinales',
    separate: true,
    order: [['id', 'ASC']]
  }
];

async function list(req, res) {
  const courses = await Curso.findAll({
    include: courseContentIncludes,
    order: [['id', 'ASC']]
  });
  res.json({
    success: true,
    data: await translateCourses(courses, requestedLanguage(req))
  });
}

async function detail(req, res) {
  const identifier = req.params.id;
  const numericId = Number(identifier);
  const where = Number.isInteger(numericId) && numericId > 0
    ? { id: numericId }
    : { codigo_interno: identifier };
  const course = await Curso.findOne({
    where,
    include: courseContentIncludes
  });
  if (!course) throw new HttpError(404, 'Curso no encontrado.');
  res.json({
    success: true,
    data: await translateCourse(course, requestedLanguage(req))
  });
}

async function createComplete(req, res) {
  const body = req.body;
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(400, 'El cuerpo de la solicitud debe ser un objeto JSON.');
  }
  const courseInput = body.curso;
  const offerInput = body.oferta;
  if (!courseInput || typeof courseInput !== 'object' || Array.isArray(courseInput)
    || !offerInput || typeof offerInput !== 'object' || Array.isArray(offerInput)) {
    throw new HttpError(400, 'Se requieren los objetos curso y oferta.');
  }
  if (!Array.isArray(body.modulos) || body.modulos.length === 0) {
    throw new HttpError(400, 'Agrega al menos un módulo al curso.');
  }
  if (!levels.has(courseInput.nivel)) {
    throw new HttpError(400, 'nivel debe ser Básico, Intermedio o Avanzado.');
  }

  const courseValues = {
    codigo_interno: requiredText(courseInput.codigo_interno, 'codigo_interno', 50),
    titulo: requiredText(courseInput.titulo, 'titulo', 200),
    descripcion_general: optionalText(courseInput.descripcion_general, 'descripcion_general'),
    objetivos: optionalText(courseInput.objetivos, 'objetivos'),
    nivel: courseInput.nivel,
    duracion_horas: optionalInteger(courseInput.duracion_horas, 'duracion_horas'),
    creditos: optionalInteger(courseInput.creditos, 'creditos'),
    idioma_imparticion_id: requiredId(courseInput.idioma_imparticion_id, 'idioma_imparticion_id'),
    institucion_id: requiredId(courseInput.institucion_id, 'institucion_id'),
    creado_por: req.user.id
  };
  const price = Number(offerInput.precio);
  if (!Number.isFinite(price) || price < 0) {
    throw new HttpError(400, 'oferta.precio debe ser un número igual o mayor que cero.');
  }
  const originalPrice = offerInput.precio_original === undefined
    || offerInput.precio_original === null
    || offerInput.precio_original === ''
    ? null
    : Number(offerInput.precio_original);
  if (originalPrice !== null && (!Number.isFinite(originalPrice) || originalPrice < 0)) {
    throw new HttpError(400, 'oferta.precio_original debe ser un número igual o mayor que cero.');
  }
  const startDate = optionalDate(offerInput.fecha_inicio, 'oferta.fecha_inicio');
  const endDate = optionalDate(offerInput.fecha_fin, 'oferta.fecha_fin');
  if (startDate && endDate && startDate > endDate) {
    throw new HttpError(400, 'oferta.fecha_fin debe ser posterior o igual a la fecha de inicio.');
  }
  const offerValues = {
    pais_id: requiredId(offerInput.pais_id, 'oferta.pais_id'),
    idioma_oferta_id: requiredId(offerInput.idioma_oferta_id, 'oferta.idioma_oferta_id'),
    moneda_precio: requiredText(offerInput.moneda_precio, 'oferta.moneda_precio', 10).toUpperCase(),
    precio: price,
    precio_original: originalPrice,
    fecha_inicio: startDate,
    fecha_fin: endDate,
    capacidad_maxima: optionalInteger(offerInput.capacidad_maxima, 'oferta.capacidad_maxima'),
    activa: true
  };
  const moduleValues = body.modulos.map((moduleInput, moduleIndex) => {
    if (!moduleInput || typeof moduleInput !== 'object' || Array.isArray(moduleInput)) {
      throw new HttpError(400, `El módulo ${moduleIndex + 1} no es válido.`);
    }
    if (!Array.isArray(moduleInput.actividades) || moduleInput.actividades.length === 0) {
      throw new HttpError(400, `El módulo ${moduleIndex + 1} debe incluir al menos una actividad.`);
    }
    return {
      titulo: requiredText(moduleInput.titulo, `modulos[${moduleIndex}].titulo`, 150),
      descripcion: optionalText(moduleInput.descripcion, `modulos[${moduleIndex}].descripcion`),
      duracion_estimada_minutos: optionalInteger(
        moduleInput.duracion_estimada_minutos,
        `modulos[${moduleIndex}].duracion_estimada_minutos`
      ),
      actividades: moduleInput.actividades.map((activityInput, activityIndex) => {
        if (!activityInput || typeof activityInput !== 'object' || Array.isArray(activityInput)) {
          throw new HttpError(
            400,
            `La actividad ${moduleIndex + 1}.${activityIndex + 1} no es válida.`
          );
        }
        const type = activityInput.tipo || 'Tarea';
        if (!activityTypes.has(type)) {
          throw new HttpError(400, `El tipo de la actividad ${moduleIndex + 1}.${activityIndex + 1} no es válido.`);
        }
        return {
          titulo: requiredText(activityInput.titulo, `actividades[${activityIndex}].titulo`, 150),
          descripcion: optionalText(
            activityInput.descripcion,
            `actividades[${activityIndex}].descripcion`
          ),
          tipo: type,
          puntaje_maximo: optionalInteger(
            activityInput.puntaje_maximo,
            `actividades[${activityIndex}].puntaje_maximo`,
            100
          ),
          tiempo_estimado_minutos: optionalInteger(
            activityInput.tiempo_estimado_minutos,
            `actividades[${activityIndex}].tiempo_estimado_minutos`
          ),
          youtube_url: optionalYoutubeUrl(activityInput.youtube_url),
          youtube_titulo: optionalText(
            activityInput.youtube_titulo,
            'youtube_titulo',
            150
          ),
          youtube_descripcion: optionalText(
            activityInput.youtube_descripcion,
            'youtube_descripcion'
          )
        };
      })
    };
  });

  const created = await sequelize.transaction(async (transaction) => {
    const course = await Curso.create(courseValues, { transaction });
    const offer = await OfertaCurso.create({
      ...offerValues,
      curso_id: course.id
    }, { transaction });
    const modules = [];
    for (let moduleIndex = 0; moduleIndex < moduleValues.length; moduleIndex += 1) {
      const moduleInput = moduleValues[moduleIndex];
      const module = await Modulo.create({
        curso_id: course.id,
        titulo: moduleInput.titulo,
        descripcion: moduleInput.descripcion,
        duracion_estimada_minutos: moduleInput.duracion_estimada_minutos,
        orden: moduleIndex + 1
      }, { transaction });
      const activities = [];
      for (let activityIndex = 0; activityIndex < moduleInput.actividades.length; activityIndex += 1) {
        const activityInput = moduleInput.actividades[activityIndex];
        const activity = await Actividad.create({
          modulo_id: module.id,
          titulo: activityInput.titulo,
          descripcion: activityInput.descripcion,
          tipo: activityInput.tipo,
          puntaje_maximo: activityInput.puntaje_maximo,
          tiempo_estimado_minutos: activityInput.tiempo_estimado_minutos,
          orden: activityIndex + 1,
          obligatoria: true,
          calificable: true
        }, { transaction });
        if (activityInput.youtube_url) {
          await RecursoMultimedia.create({
            actividad_id: activity.id,
            tipo: 'Video',
            url: activityInput.youtube_url,
            titulo: activityInput.youtube_titulo || activityInput.titulo,
            descripcion: activityInput.youtube_descripcion
              || `Video complementario para ${activityInput.titulo}.`,
            orden: 1,
            formato: 'YouTube'
          }, { transaction });
        }
        activities.push(activity);
      }
      modules.push({ ...module.toJSON(), actividades: activities.map((item) => item.toJSON()) });
    }
    const evaluacion = await EvaluacionFinal.create({
      curso_id: course.id,
      titulo: `Evaluación final: ${course.titulo}`,
      descripcion: 'Evaluación integradora de conocimientos y aplicación.',
      puntaje_maximo: 100,
      duracion_minutos: 90,
      numero_intentos_permitidos: 2,
      requiere_supervision: false
    }, { transaction });
    return { curso: course, oferta: offer, modulos: modules, evaluacion };
  });

  res.status(201).json({
    success: true,
    data: {
      curso: created.curso.toJSON(),
      oferta: created.oferta.toJSON(),
      modulos: created.modulos,
      evaluacion: created.evaluacion.toJSON()
    }
  });
}

function normalizeEditedResource(resourceInput, index, activityIndex) {
  if (!resourceInput || typeof resourceInput !== 'object' || Array.isArray(resourceInput)) {
    throw new HttpError(400, `El recurso ${activityIndex + 1}.${index + 1} no es válido.`);
  }
  const type = resourceInput.tipo || 'Enlace';
  if (!resourceTypes.has(type)) {
    throw new HttpError(400, `El tipo del recurso ${activityIndex + 1}.${index + 1} no es válido.`);
  }
  return {
    id: optionalId(resourceInput.id, 'recursos.id'),
    tipo: type,
    url: requiredText(resourceInput.url, 'recursos.url', 2048),
    titulo: optionalText(resourceInput.titulo, 'recursos.titulo', 150),
    descripcion: optionalText(resourceInput.descripcion, 'recursos.descripcion'),
    formato: optionalText(resourceInput.formato, 'recursos.formato', 20),
    orden: optionalInteger(resourceInput.orden, 'recursos.orden', index + 1)
  };
}

function normalizeEditedCourse(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)
    || !body.curso || typeof body.curso !== 'object' || Array.isArray(body.curso)
    || !body.oferta || typeof body.oferta !== 'object' || Array.isArray(body.oferta)) {
    throw new HttpError(400, 'Se requieren los objetos curso y oferta.');
  }
  if (!Array.isArray(body.modulos) || body.modulos.length === 0) {
    throw new HttpError(400, 'Agrega al menos un módulo al curso.');
  }

  const courseInput = body.curso;
  const offerInput = body.oferta;
  if (!levels.has(courseInput.nivel)) {
    throw new HttpError(400, 'nivel debe ser Básico, Intermedio o Avanzado.');
  }
  const course = {
    titulo: requiredText(courseInput.titulo, 'titulo', 200),
    descripcion_general: optionalText(courseInput.descripcion_general, 'descripcion_general'),
    objetivos: optionalText(courseInput.objetivos, 'objetivos'),
    nivel: courseInput.nivel,
    duracion_horas: optionalInteger(courseInput.duracion_horas, 'duracion_horas'),
    creditos: optionalInteger(courseInput.creditos, 'creditos'),
    idioma_imparticion_id: requiredId(courseInput.idioma_imparticion_id, 'idioma_imparticion_id'),
    institucion_id: requiredId(courseInput.institucion_id, 'institucion_id')
  };

  const price = Number(offerInput.precio);
  if (!Number.isFinite(price) || price < 0) {
    throw new HttpError(400, 'oferta.precio debe ser un número igual o mayor que cero.');
  }
  const originalPrice = offerInput.precio_original === undefined
    || offerInput.precio_original === null
    || offerInput.precio_original === ''
    ? null
    : Number(offerInput.precio_original);
  if (originalPrice !== null && (!Number.isFinite(originalPrice) || originalPrice < 0)) {
    throw new HttpError(400, 'oferta.precio_original debe ser un número igual o mayor que cero.');
  }
  const startDate = optionalDate(offerInput.fecha_inicio, 'oferta.fecha_inicio');
  const endDate = optionalDate(offerInput.fecha_fin, 'oferta.fecha_fin');
  if (startDate && endDate && startDate > endDate) {
    throw new HttpError(400, 'oferta.fecha_fin debe ser posterior o igual a la fecha de inicio.');
  }
  const offer = {
    pais_id: requiredId(offerInput.pais_id, 'oferta.pais_id'),
    idioma_oferta_id: requiredId(offerInput.idioma_oferta_id, 'oferta.idioma_oferta_id'),
    moneda_precio: requiredText(offerInput.moneda_precio, 'oferta.moneda_precio', 10).toUpperCase(),
    precio: price,
    precio_original: originalPrice,
    fecha_inicio: startDate,
    fecha_fin: endDate,
    capacidad_maxima: optionalInteger(offerInput.capacidad_maxima, 'oferta.capacidad_maxima'),
    activa: requiredBoolean(offerInput.activa, 'oferta.activa')
  };

  const modules = body.modulos.map((moduleInput, moduleIndex) => {
    if (!moduleInput || typeof moduleInput !== 'object' || Array.isArray(moduleInput)) {
      throw new HttpError(400, `El módulo ${moduleIndex + 1} no es válido.`);
    }
    if (!Array.isArray(moduleInput.actividades) || moduleInput.actividades.length === 0) {
      throw new HttpError(400, `El módulo ${moduleIndex + 1} debe incluir al menos una actividad.`);
    }
    return {
      id: optionalId(moduleInput.id, `modulos[${moduleIndex}].id`),
      titulo: requiredText(moduleInput.titulo, `modulos[${moduleIndex}].titulo`, 150),
      descripcion: optionalText(moduleInput.descripcion, `modulos[${moduleIndex}].descripcion`),
      duracion_estimada_minutos: optionalInteger(
        moduleInput.duracion_estimada_minutos,
        `modulos[${moduleIndex}].duracion_estimada_minutos`
      ),
      actividades: moduleInput.actividades.map((activityInput, activityIndex) => {
        if (!activityInput || typeof activityInput !== 'object' || Array.isArray(activityInput)) {
          throw new HttpError(400, `La actividad ${moduleIndex + 1}.${activityIndex + 1} no es válida.`);
        }
        const type = activityInput.tipo || 'Tarea';
        if (!activityTypes.has(type)) {
          throw new HttpError(400, `El tipo de la actividad ${moduleIndex + 1}.${activityIndex + 1} no es válido.`);
        }
        let resources;
        if (activityInput.recursos !== undefined) {
          if (!Array.isArray(activityInput.recursos)) {
            throw new HttpError(400, `recursos de la actividad ${moduleIndex + 1}.${activityIndex + 1} debe ser una lista.`);
          }
          resources = activityInput.recursos.map((resource, index) =>
            normalizeEditedResource(resource, index, moduleIndex)
          );
        } else if (activityInput.youtube_url !== undefined) {
          const youtubeUrl = optionalYoutubeUrl(activityInput.youtube_url);
          resources = youtubeUrl ? [{
            id: optionalId(activityInput.youtube_resource_id, 'youtube_resource_id'),
            tipo: 'Video',
            url: youtubeUrl,
            titulo: optionalText(activityInput.youtube_titulo, 'youtube_titulo', 150)
              || requiredText(activityInput.titulo, 'titulo', 150),
            descripcion: optionalText(activityInput.youtube_descripcion, 'youtube_descripcion'),
            formato: 'YouTube',
            orden: 1
          }] : [];
        }
        return {
          id: optionalId(activityInput.id, `modulos[${moduleIndex}].actividades[${activityIndex}].id`),
          titulo: requiredText(activityInput.titulo, `actividades[${activityIndex}].titulo`, 150),
          descripcion: optionalText(activityInput.descripcion, `actividades[${activityIndex}].descripcion`),
          tipo: type,
          puntaje_maximo: optionalInteger(activityInput.puntaje_maximo, 'puntaje_maximo', 100),
          tiempo_estimado_minutos: optionalInteger(
            activityInput.tiempo_estimado_minutos,
            'tiempo_estimado_minutos'
          ),
          resources
        };
      })
    };
  });

  return { course, offer, modules };
}

async function removeActivitySafely(activityId, transaction) {
  const activity = await Actividad.findByPk(activityId, {
    transaction,
    lock: transaction.LOCK.UPDATE
  });
  if (!activity) return;
  const deliveryCount = await EntregaActividad.count({
    where: { actividad_id: activity.id },
    transaction
  });
  if (deliveryCount > 0) {
    throw new HttpError(
      409,
      `No se puede eliminar la actividad "${activity.titulo}" porque ya tiene entregas asociadas.`
    );
  }
  await activity.destroy({ transaction });
}

async function editor(req, res) {
  const courseId = requiredId(req.params.id, 'id');
  const [course, offer] = await Promise.all([
    Curso.findByPk(courseId, { include: courseContentIncludes }),
    OfertaCurso.findOne({
      where: { curso_id: courseId, activa: true },
      order: [['id', 'DESC']]
    })
  ]);
  if (!course) throw new HttpError(404, 'Curso no encontrado.');
  if (!offer) throw new HttpError(409, 'El curso no tiene una oferta activa para editar.');
  res.json({
    success: true,
    data: { curso: course.toJSON(), oferta: offer.toJSON() }
  });
}

async function updateComplete(req, res) {
  const courseId = requiredId(req.params.id, 'id');
  const input = normalizeEditedCourse(req.body);
  const result = await sequelize.transaction(async (transaction) => {
    const course = await Curso.findByPk(courseId, {
      transaction,
      lock: transaction.LOCK.UPDATE
    });
    if (!course) throw new HttpError(404, 'Curso no encontrado.');
    const offer = await OfertaCurso.findOne({
      where: { curso_id: courseId, activa: true },
      transaction,
      lock: transaction.LOCK.UPDATE
    });
    if (!offer) throw new HttpError(409, 'El curso no tiene una oferta activa para editar.');
    const original = await Curso.findByPk(courseId, {
      transaction,
      include: courseContentIncludes
    });
    const previousCourse = original.toJSON();

    const modules = await Modulo.findAll({
      where: { curso_id: courseId },
      transaction,
      order: [['orden', 'ASC']]
    });
    const moduleById = new Map(modules.map((module) => [module.id, module]));
    const activities = modules.length
      ? await Actividad.findAll({
        where: { modulo_id: modules.map((module) => module.id) },
        transaction,
        order: [['orden', 'ASC']]
      })
      : [];
    const activityById = new Map(activities.map((activity) => [activity.id, activity]));
    const resources = activities.length
      ? await RecursoMultimedia.findAll({
        where: { actividad_id: activities.map((activity) => activity.id) },
        transaction,
        order: [['orden', 'ASC']]
      })
      : [];
    const resourceById = new Map(resources.map((resource) => [resource.id, resource]));

    const seenModules = new Set();
    const seenActivities = new Set();
    const seenResources = new Set();
    for (const moduleInput of input.modules) {
      if (moduleInput.id) {
        if (!moduleById.has(moduleInput.id) || seenModules.has(moduleInput.id)) {
          throw new HttpError(400, 'Uno de los módulos no pertenece al curso o está repetido.');
        }
        seenModules.add(moduleInput.id);
      }
      for (const activityInput of moduleInput.actividades) {
        if (activityInput.id) {
          const activity = activityById.get(activityInput.id);
          if (!activity || activity.modulo_id !== moduleInput.id
            || seenActivities.has(activityInput.id)) {
            throw new HttpError(400, 'Una de las actividades no pertenece a su módulo o está repetida.');
          }
          seenActivities.add(activityInput.id);
        }
        for (const resourceInput of activityInput.resources || []) {
          if (!resourceInput.id) continue;
          const resource = resourceById.get(resourceInput.id);
          if (!activityInput.id || !resource
            || resource.actividad_id !== activityInput.id
            || seenResources.has(resourceInput.id)) {
            throw new HttpError(400, 'Uno de los recursos no pertenece a su actividad o está repetido.');
          }
          seenResources.add(resourceInput.id);
        }
      }
    }

    await course.update(input.course, { transaction });
    await offer.update(input.offer, { transaction });

    const keptModuleIds = new Set();
    for (let moduleIndex = 0; moduleIndex < input.modules.length; moduleIndex += 1) {
      const moduleInput = input.modules[moduleIndex];
      const module = moduleInput.id
        ? moduleById.get(moduleInput.id)
        : await Modulo.create({ curso_id: courseId }, { transaction });
      await module.update({
        titulo: moduleInput.titulo,
        descripcion: moduleInput.descripcion,
        duracion_estimada_minutos: moduleInput.duracion_estimada_minutos,
        orden: moduleIndex + 1
      }, { transaction });
      keptModuleIds.add(module.id);

      const keptActivityIds = new Set();
      const existingModuleActivities = activities.filter(
        (activity) => activity.modulo_id === module.id
      );
      for (
        let activityIndex = 0;
        activityIndex < moduleInput.actividades.length;
        activityIndex += 1
      ) {
        const activityInput = moduleInput.actividades[activityIndex];
        const activity = activityInput.id
          ? activityById.get(activityInput.id)
          : await Actividad.create({ modulo_id: module.id }, { transaction });
        await activity.update({
          titulo: activityInput.titulo,
          descripcion: activityInput.descripcion,
          tipo: activityInput.tipo,
          puntaje_maximo: activityInput.puntaje_maximo,
          tiempo_estimado_minutos: activityInput.tiempo_estimado_minutos,
          orden: activityIndex + 1,
          ...(activityInput.id ? {} : { obligatoria: true, calificable: true })
        }, { transaction });
        keptActivityIds.add(activity.id);
        if (activityInput.resources !== undefined) {
          const currentResources = resources.filter(
            (resource) => resource.actividad_id === activity.id
          );
          const keptResourceIds = new Set();
          for (let resourceIndex = 0; resourceIndex < activityInput.resources.length; resourceIndex += 1) {
            const resourceInput = activityInput.resources[resourceIndex];
            const values = {
              tipo: resourceInput.tipo,
              url: resourceInput.url,
              titulo: resourceInput.titulo,
              descripcion: resourceInput.descripcion,
              formato: resourceInput.formato,
              orden: resourceInput.orden ?? resourceIndex + 1
            };
            const resource = resourceInput.id
              ? resourceById.get(resourceInput.id)
              : await RecursoMultimedia.create({
                actividad_id: activity.id,
                ...values
              }, { transaction });
            if (resourceInput.id) await resource.update(values, { transaction });
            keptResourceIds.add(resource.id);
          }
          for (const resource of currentResources) {
            if (!keptResourceIds.has(resource.id)) {
              await resource.destroy({ transaction });
            }
          }
        }
      }

      for (const activity of existingModuleActivities) {
        if (!keptActivityIds.has(activity.id)) {
          await removeActivitySafely(activity.id, transaction);
        }
      }
    }

    for (const module of modules) {
      if (keptModuleIds.has(module.id)) continue;
      for (const activity of activities.filter((item) => item.modulo_id === module.id)) {
        await removeActivitySafely(activity.id, transaction);
      }
      await module.destroy({ transaction });
    }

    const updatedCourse = await Curso.findByPk(courseId, {
      transaction,
      include: courseContentIncludes
    });
    const updatedOffer = await OfertaCurso.findByPk(offer.id, { transaction });
    return {
      previousCourse,
      curso: updatedCourse.toJSON(),
      oferta: updatedOffer.toJSON()
    };
  });

  if (courseTextFingerprint(result.previousCourse) !== courseTextFingerprint(result.curso)) {
    invalidateCourseTranslations(result.previousCourse);
    invalidateCourseTranslations(result.curso);
  }
  res.json({
    success: true,
    data: { curso: result.curso, oferta: result.oferta }
  });
}

module.exports = { list, detail, editor, createComplete, updateComplete };
