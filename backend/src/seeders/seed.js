const bcrypt = require('bcryptjs');
const fs = require('fs');
const path = require('path');
const { Op, QueryTypes } = require('sequelize');
const {
  sequelize,
  Pais,
  Idioma,
  Institucion,
  AcuerdoLegal,
  Usuario,
  Estudiante,
  Instructor,
  Curso,
  CursoAcuerdo,
  OfertaCurso,
  Modulo,
  Actividad,
  RecursoMultimedia,
  EvaluacionFinal,
  Inscripcion,
  EntregaActividad,
  TransaccionPago,
  Certificado
} = require('../models');
const paymentService = require('../services/payment.service');
const blockchainService = require('../services/blockchain.service');

async function ensureOne(Model, where, defaults) {
  const found = await Model.findOne({ where });
  if (found) return found;
  return Model.create({ ...where, ...defaults });
}

async function ensureUser({ email, password, nombre, apellido, countryId, languageId }) {
  const rounds = Number(process.env.BCRYPT_SALT_ROUNDS || 10);
  let user = await Usuario.findOne({ where: { email } });
  if (!user) {
    user = await Usuario.create({
      email,
      hash_contrasena: await bcrypt.hash(password, rounds),
      nombre,
      apellido,
      pais_residencia_id: countryId,
      idioma_preferido_id: languageId,
      activo: true,
      email_verificado: true,
      email_confirmado: true
    });
  } else if (!(await bcrypt.compare(password, user.hash_contrasena))) {
    await user.update({ hash_contrasena: await bcrypt.hash(password, rounds) });
  }
  return user;
}

async function verifySchema() {
  await sequelize.authenticate();
  const expected = Object.values(sequelize.models).map((model) => model.getTableName());
  const queryInterface = sequelize.getQueryInterface();
  const getExistingNames = async () => {
    const tables = await queryInterface.showAllTables();
    return new Set(tables.map((table) =>
      typeof table === 'string' ? table.toLowerCase() : String(table.tableName).toLowerCase()
    ));
  };
  let existingNames = await getExistingNames();
  let missing = expected.filter((table) => !existingNames.has(String(table).toLowerCase()));

  if (missing.length === expected.length) {
    const schemaPath = path.resolve(__dirname, '../../../database/init.sql');
    const schemaSql = fs.readFileSync(schemaPath, 'utf8');
    const statements = [...schemaSql.matchAll(/CREATE TABLE \w+ \([\s\S]*?\n\);/g)];
    if (statements.length !== expected.length) {
      throw new Error(`init.sql debe declarar exactamente ${expected.length} tablas.`);
    }
    await sequelize.transaction(async (transaction) => {
      for (const statement of statements) {
        await sequelize.query(statement[0], { transaction });
      }
    });
    existingNames = await getExistingNames();
    missing = expected.filter((table) => !existingNames.has(String(table).toLowerCase()));
  }

  if (missing.length) {
    throw new Error(
      `Faltan tablas del esquema oficial (${missing.join(', ')}). ` +
      'Comprueba database/init.sql y la configuración de PostgreSQL; no se ejecutará sequelize.sync().'
    );
  }

  const [certificateTimestampColumn] = await sequelize.query(`
    SELECT data_type
    FROM information_schema.columns
    WHERE table_schema = current_schema()
      AND table_name = 'certificado'
      AND column_name = 'timestamp_blockchain'
  `, { type: QueryTypes.SELECT });
  if (!certificateTimestampColumn) {
    throw new Error('Falta la columna certificado.timestamp_blockchain en el esquema.');
  }
  if (certificateTimestampColumn.data_type === 'timestamp without time zone') {
    await sequelize.query(`
      ALTER TABLE certificado
      ALTER COLUMN timestamp_blockchain TYPE TIMESTAMPTZ
      USING timestamp_blockchain AT TIME ZONE 'UTC'
    `);
  }
}

async function seedCatalogs() {
  const countryData = [
    { codigo_iso: 'MX', nombre: 'México', idioma_oficial: 'Español', moneda: 'MXN', formato_fecha: 'DD/MM/YYYY', zona_horaria: 'America/Mexico_City' },
    { codigo_iso: 'ES', nombre: 'España', idioma_oficial: 'Español', moneda: 'EUR', formato_fecha: 'DD/MM/YYYY', zona_horaria: 'Europe/Madrid' },
    { codigo_iso: 'US', nombre: 'Estados Unidos', idioma_oficial: 'English', moneda: 'USD', formato_fecha: 'MM/DD/YYYY', zona_horaria: 'America/New_York' },
    { codigo_iso: 'CO', nombre: 'Colombia', idioma_oficial: 'Español', moneda: 'COP', formato_fecha: 'DD/MM/YYYY', zona_horaria: 'America/Bogota' }
  ];
  const countries = {};
  for (const data of countryData) {
    countries[data.codigo_iso] = await ensureOne(Pais, { codigo_iso: data.codigo_iso }, data);
  }

  const languageData = [
    { codigo_iso: 'es', nombre: 'Español', direccion_escritura: 'LTR' },
    { codigo_iso: 'en', nombre: 'English', direccion_escritura: 'LTR' },
    { codigo_iso: 'fr', nombre: 'Français', direccion_escritura: 'LTR' },
    { codigo_iso: 'pt', nombre: 'Português', direccion_escritura: 'LTR' }
  ];
  const languages = {};
  for (const data of languageData) {
    languages[data.codigo_iso] = await ensureOne(Idioma, { codigo_iso: data.codigo_iso }, data);
  }
  return { countries, languages };
}

async function seedAcademicData(countries, languages) {
  const institutionData = [
    {
      nombre: 'Instituto EduChain de Tecnología',
      razon_social: 'Instituto EduChain de Tecnología S.C.',
      registro_nacional: 'MX-EDU-2026-001',
      sitio_web: 'https://educhain.test',
      pais_id: countries.MX.id
    },
    {
      nombre: 'Centro Iberoamericano de Formación',
      razon_social: 'Centro Iberoamericano de Formación S.L.',
      registro_nacional: 'ES-CIF-2026-014',
      sitio_web: 'https://formacion.educhain.test',
      pais_id: countries.ES.id
    }
  ];
  const institutions = {};
  for (const data of institutionData) {
    institutions[data.pais_id] = await ensureOne(
      Institucion,
      { registro_nacional: data.registro_nacional },
      { ...data, activa: true }
    );
  }

  const agreementData = [
    {
      nombre: 'Reconocimiento de Validez Oficial de Estudios',
      tipo: 'RVOE',
      numero_oficial: 'RVOE-EDU-2026-001',
      entidad_emisora: 'Secretaría de Educación Pública',
      pais_id: countries.MX.id,
      documento_referencia: 'https://www.gob.mx/sep',
      fecha_emision: '2026-01-15'
    },
    {
      nombre: 'Acreditación de Formación Digital',
      tipo: 'Acreditación',
      numero_oficial: 'ACR-ES-2026-014',
      entidad_emisora: 'Agencia Nacional de Evaluación de la Calidad',
      pais_id: countries.ES.id,
      documento_referencia: 'https://www.aneca.es',
      fecha_emision: '2026-02-01'
    },
    {
      nombre: 'Registro de Formación Profesional',
      tipo: 'Registro Calificado',
      numero_oficial: 'RC-CO-2026-022',
      entidad_emisora: 'Ministerio de Educación Nacional',
      pais_id: countries.CO.id,
      documento_referencia: 'https://www.mineducacion.gov.co',
      fecha_emision: '2026-02-10'
    },
    {
      nombre: 'Autorización de Programa Académico',
      tipo: 'Autorización',
      numero_oficial: 'AUTH-US-2026-003',
      entidad_emisora: 'State Education Board',
      pais_id: countries.US.id,
      documento_referencia: 'https://www.ed.gov',
      fecha_emision: '2026-02-15'
    }
  ];
  const agreements = {};
  for (const data of agreementData) {
    agreements[data.numero_oficial] = await ensureOne(
      AcuerdoLegal,
      { numero_oficial: data.numero_oficial },
      { ...data, vigente: true }
    );
  }

  const instructor = await ensureUser({
    email: 'instructor@educhain.test',
    password: 'Instructor123!',
    nombre: 'Lucía',
    apellido: 'Herrera',
    countryId: countries.MX.id,
    languageId: languages.es.id
  });
  await ensureOne(Instructor, { usuario_id: instructor.id }, {
    especialidad: 'Desarrollo de software y educación digital',
    biografia: 'Instructora de tecnología con experiencia en formación profesional.',
    curriculum_url: 'https://educhain.test/instructores/lucia-herrera',
    verificado: true
  });

  const student = await ensureUser({
    email: 'estudiante@educhain.test',
    password: 'Estudiante123!',
    nombre: 'Mateo',
    apellido: 'Rivera',
    countryId: countries.MX.id,
    languageId: languages.es.id
  });
  const studentProfile = await ensureOne(Estudiante, { usuario_id: student.id }, {
    matricula: 'EDU-STU-2026-001',
    nivel_educativo: 'Universitario',
    ocupacion: 'Desarrollador junior',
    intereses: 'JavaScript, datos y aprendizaje en línea'
  });

  const courses = [
    {
      codigo_interno: 'WEB-FULLSTACK-101',
      titulo: 'Fundamentos de Desarrollo Web Full-Stack',
      descripcion_general: 'Construye aplicaciones web desde la interfaz hasta la API.',
      objetivos: 'Diseñar interfaces, crear APIs y comprender persistencia relacional.',
      nivel: 'Básico',
      duracion_horas: 40,
      creditos: 4,
      idioma_imparticion_id: languages.es.id,
      institucion_id: institutions[countries.MX.id].id,
      acuerdo: agreements['RVOE-EDU-2026-001']
    },
    {
      codigo_interno: 'DATA-ANALYTICS-201',
      titulo: 'Analítica de Datos Aplicada',
      descripcion_general: 'Transforma datos en métricas útiles para la toma de decisiones.',
      objetivos: 'Preparar datos, interpretar indicadores y comunicar resultados.',
      nivel: 'Intermedio',
      duracion_horas: 32,
      creditos: 3,
      idioma_imparticion_id: languages.es.id,
      institucion_id: institutions[countries.ES.id].id,
      acuerdo: agreements['ACR-ES-2026-014']
    },
    {
      codigo_interno: 'CLOUD-SECURITY-301',
      titulo: 'Arquitectura Segura en la Nube',
      descripcion_general: 'Aplica controles básicos de seguridad en sistemas cloud.',
      objetivos: 'Modelar amenazas, configurar controles y evaluar riesgos comunes.',
      nivel: 'Avanzado',
      duracion_horas: 48,
      creditos: 5,
      idioma_imparticion_id: languages.en.id,
      institucion_id: institutions[countries.MX.id].id,
      acuerdo: agreements['RVOE-EDU-2026-001']
    }
  ];

  const activityContentByCourse = {
    'WEB-FULLSTACK-101': [
      {
        description: 'Construye una página de presentación con encabezado, navegación, sección de características y formulario. Usa HTML semántico y CSS adaptable, y explica qué ajustes permiten que el diseño funcione en móvil.',
        video: {
          titulo: 'HTML y CSS: construye una página adaptable',
          descripcion: 'Tutorial práctico para estructurar una página con HTML y aplicar estilos CSS a sus componentes.',
          url: 'https://www.youtube.com/watch?v=G3e-cpL7ofc'
        }
      },
      {
        description: 'Añade interactividad a la página: escucha el envío del formulario, valida sus campos y muestra mensajes de estado modificando el DOM. Describe cómo probar los casos válido e inválido.',
        video: {
          titulo: 'JavaScript: manipulación del DOM',
          descripcion: 'Explica cómo seleccionar, crear y actualizar elementos HTML con JavaScript.',
          url: 'https://www.youtube.com/watch?v=5fb2aPlgoys'
        }
      },
      {
        description: 'Diseña una API REST para administrar cursos. Define rutas para consultar, crear, actualizar y eliminar registros, elige códigos HTTP apropiados y describe cómo validar cada solicitud.',
        video: {
          titulo: 'Node.js y Express: aplicación web con PostgreSQL',
          descripcion: 'Recorrido por la creación de una aplicación web con Node.js, Express y PostgreSQL.',
          url: 'https://www.youtube.com/watch?v=G8uL0lFFoN0'
        }
      },
      {
        description: 'Conecta la API a PostgreSQL: define una tabla para cursos, implementa operaciones CRUD con consultas parametrizadas y explica cómo responder cuando no se encuentra un registro.',
        video: {
          titulo: 'API REST con Express y PostgreSQL',
          descripcion: 'Tutorial paso a paso para conectar Express con PostgreSQL y exponer operaciones REST.',
          url: 'https://www.youtube.com/watch?v=TYB-Lz8YGFk'
        }
      }
    ],
    'DATA-ANALYTICS-201': [
      {
        description: 'Consulta un conjunto de ventas con SQL. Calcula ingresos por región y mes usando filtros, agrupaciones y uniones; identifica la región con mayor facturación y justifica el resultado con la consulta.',
        video: {
          titulo: 'SQL: filtros, agrupaciones y uniones',
          descripcion: 'Curso de SQL que recorre consultas, agregaciones, subconsultas y joins.',
          url: 'https://www.youtube.com/watch?v=HXV3zeQKqGY'
        }
      },
      {
        description: 'Carga un CSV en Pandas, revisa tipos de datos y valores faltantes, elimina duplicados y normaliza fechas y categorías. Entrega un resumen de los cambios y exporta el conjunto limpio.',
        video: {
          titulo: 'Limpieza y transformación de datos con Pandas',
          descripcion: 'Ejercicios prácticos de análisis y limpieza de datos usando Python y Pandas.',
          url: 'https://www.youtube.com/watch?v=gtjxAH8uaP0'
        }
      },
      {
        description: 'Realiza un análisis exploratorio: describe la distribución de las variables principales, localiza valores atípicos y calcula correlaciones. Incluye tres visualizaciones y una conclusión respaldada por los datos.',
        video: {
          titulo: 'Análisis exploratorio con Python y visualización',
          descripcion: 'Proceso de análisis de datos con Pandas, Matplotlib y Seaborn, desde la limpieza hasta los gráficos.',
          url: 'https://www.youtube.com/watch?v=r-uOLxNrNk8'
        }
      },
      {
        description: 'Prepara un tablero para responsables de negocio con tres KPI, una comparación temporal y un desglose por categoría. Justifica el tipo de gráfico de cada indicador y redacta dos recomendaciones basadas en los resultados.',
        video: {
          titulo: 'De datos sin procesar a un dashboard de KPI',
          descripcion: 'Demostración de cómo preparar datos, elegir indicadores y organizarlos en un tablero claro.',
          url: 'https://www.youtube.com/watch?v=2oCQuuj7sXk'
        }
      }
    ],
    'CLOUD-SECURITY-301': [
      {
        description: 'Elabora un modelo de amenazas para una aplicación en la nube: enumera activos, actores y límites de confianza, identifica tres amenazas y propone un control preventivo o de detección para cada una.',
        video: {
          titulo: 'AWS IAM: políticas y principio de mínimo privilegio',
          descripcion: 'Sesión técnica sobre políticas IAM, permisos mínimos y análisis de acceso en AWS.',
          url: 'https://www.youtube.com/watch?v=pKPiPplJNak'
        }
      },
      {
        description: 'Diseña una VPC con subredes públicas y privadas para una aplicación web. Define rutas y reglas de grupos de seguridad que permitan solo el tráfico necesario y explica cómo comprobarías que la base de datos no es pública.',
        video: {
          titulo: 'Seguridad de red en AWS VPC',
          descripcion: 'Explicación visual de subredes, tablas de rutas, NAT y grupos de seguridad de una VPC.',
          url: 'https://www.youtube.com/watch?v=EhEFAqDDr6Q'
        }
      },
      {
        description: 'Configura una estrategia de auditoría con CloudTrail: indica qué eventos registrar, dónde conservar los logs y cómo detectar una modificación inesperada de permisos. Describe los primeros pasos de respuesta al incidente.',
        video: {
          titulo: 'Auditoría y registros de acceso con AWS CloudTrail',
          descripcion: 'Demostración de CloudTrail, registros de acceso y VPC Flow Logs para auditar actividad.',
          url: 'https://www.youtube.com/watch?v=ZtQbcFx6JOY'
        }
      },
      {
        description: 'Propón un esquema de cifrado para datos almacenados en la nube. Explica el uso de claves KMS, quién puede utilizarlas, cómo rotarlas y qué registros revisar para detectar un uso no autorizado.',
        video: {
          titulo: 'AWS KMS: claves y cifrado de datos',
          descripcion: 'Introducción a AWS Key Management Service y al uso de claves para proteger datos.',
          url: 'https://www.youtube.com/watch?v=Egob_aJ4lMk'
        }
      }
    ]
  };

  const courseRows = [];
  for (const data of courses) {
    const course = await ensureOne(
      Curso,
      { codigo_interno: data.codigo_interno },
      {
        titulo: data.titulo,
        descripcion_general: data.descripcion_general,
        objetivos: data.objetivos,
        nivel: data.nivel,
        duracion_horas: data.duracion_horas,
        creditos: data.creditos,
        idioma_imparticion_id: data.idioma_imparticion_id,
        institucion_id: data.institucion_id,
        requiere_validacion_oficial: true,
        creado_por: instructor.id
      }
    );
    courseRows.push({ course, agreement: data.acuerdo });

    await ensureOne(CursoAcuerdo, {
      curso_id: course.id,
      acuerdo_legal_id: data.acuerdo.id
    }, { vigente: true, notas: 'Vinculación de acreditación incluida en los datos de demostración.' });

    const offerCountry = data.codigo_interno === 'DATA-ANALYTICS-201' ? countries.ES
      : (data.codigo_interno === 'CLOUD-SECURITY-301' ? countries.US : countries.MX);
    const currency = offerCountry.moneda;
    const offer = await ensureOne(OfertaCurso, {
      curso_id: course.id,
      pais_id: offerCountry.id,
      idioma_oferta_id: data.codigo_interno === 'CLOUD-SECURITY-301' ? languages.en.id : languages.es.id
    }, {
      moneda_precio: currency,
      precio: data.codigo_interno === 'DATA-ANALYTICS-201' ? '149.00' : '199.00',
      precio_original: data.codigo_interno === 'DATA-ANALYTICS-201' ? '179.00' : '249.00',
      fecha_inicio: '2026-01-01',
      fecha_fin: '2027-12-31',
      capacidad_maxima: 40,
      inscritos_actuales: 0,
      activa: true
    });

    const modules = [];
    for (let moduleIndex = 1; moduleIndex <= 2; moduleIndex += 1) {
      const module = await ensureOne(Modulo, {
        curso_id: course.id,
        titulo: moduleIndex === 1 ? 'Conceptos esenciales' : 'Aplicación práctica'
      }, {
        descripcion: moduleIndex === 1
          ? 'Conceptos y herramientas fundamentales del curso.'
          : 'Ejercicios prácticos y consolidación de competencias.',
        orden: moduleIndex,
        duracion_estimada_minutos: 300
      });
      modules.push(module);

      for (let activityIndex = 1; activityIndex <= 2; activityIndex += 1) {
        const activityTitle = `Actividad ${moduleIndex}.${activityIndex}: ${
          activityIndex === 1 ? 'Práctica guiada' : 'Entrega aplicada'
        }`;
        const contentIndex = (moduleIndex - 1) * 2 + activityIndex - 1;
        const activityContent = activityContentByCourse[data.codigo_interno][contentIndex];
        const activity = await ensureOne(Actividad, {
          modulo_id: module.id,
          titulo: activityTitle
        }, {
          descripcion: activityContent.description,
          tipo: activityIndex === 1 ? 'Cuestionario' : 'Tarea',
          orden: activityIndex,
          puntaje_maximo: 100,
          tiempo_estimado_minutos: 45,
          fecha_publicacion: '2026-01-01',
          fecha_limite_entrega: '2027-12-31',
          obligatoria: true,
          calificable: true
        });
        await activity.update({ descripcion: activityContent.description });

        const resourceData = {
          tipo: 'Video',
          titulo: activityContent.video.titulo,
          descripcion: activityContent.video.descripcion,
          url: activityContent.video.url,
          orden: 1,
          formato: 'YouTube',
          tamanio_bytes: null,
          hash_checksum: null
        };
        const resource = await RecursoMultimedia.findOne({
          where: { actividad_id: activity.id },
          order: [['id', 'ASC']]
        });
        if (resource) await resource.update(resourceData);
        else await RecursoMultimedia.create({
          actividad_id: activity.id,
          ...resourceData
        });
      }
    }

    await ensureOne(EvaluacionFinal, { curso_id: course.id }, {
      titulo: `Evaluación final: ${course.titulo}`,
      descripcion: 'Evaluación integradora de conocimientos y aplicación.',
      puntaje_maximo: 100,
      duracion_minutos: 90,
      numero_intentos_permitidos: 2,
      fecha_publicacion: '2026-01-01',
      fecha_limite: '2027-12-31',
      requiere_supervision: false
    });

    courseRows[courseRows.length - 1].offer = offer;
    courseRows[courseRows.length - 1].modules = modules;
  }

  const completed = await ensureOne(Inscripcion, {
    estudiante_id: studentProfile.id,
    oferta_curso_id: courseRows[0].offer.id
  }, {
    estado: 'Completado',
    precio_pagado: courseRows[0].offer.precio,
    moneda_pagado: courseRows[0].offer.moneda_precio,
    fecha_inscripcion: '2026-01-05',
    fecha_inicio_real: '2026-01-06',
    fecha_completado: '2026-03-15',
    progreso_porcentaje: 100,
    calificacion_final: '94.50',
    certificado_emitido: false
  });
  const inProgress = await ensureOne(Inscripcion, {
    estudiante_id: studentProfile.id,
    oferta_curso_id: courseRows[1].offer.id
  }, {
    estado: 'Activo',
    precio_pagado: courseRows[1].offer.precio,
    moneda_pagado: courseRows[1].offer.moneda_precio,
    fecha_inscripcion: '2026-04-10',
    fecha_inicio_real: '2026-04-11',
    progreso_porcentaje: 50,
    certificado_emitido: false
  });

  for (const [enrollment, courseRow, count] of [
    [completed, courseRows[0], 4],
    [inProgress, courseRows[1], 2]
  ]) {
    const activities = [];
    for (const module of courseRow.modules) {
      const rows = await Actividad.findAll({
        where: { modulo_id: module.id },
        order: [['orden', 'ASC']]
      });
      activities.push(...rows);
    }
    for (const activity of activities.slice(0, count)) {
      await ensureOne(EntregaActividad, {
        inscripcion_id: enrollment.id,
        actividad_id: activity.id
      }, {
        respuesta_texto: 'Entrega de demostración revisada.',
        estado: 'Calificado',
        fecha_entrega: new Date('2026-03-01T12:00:00Z'),
        fecha_calificacion: new Date('2026-03-02T12:00:00Z'),
        puntaje_obtenido: '95.00',
        retroalimentacion: 'Buen trabajo; cumple los criterios de la actividad.',
        calificado_por: instructor.id
      });
    }
  }

  for (const enrollment of [completed, inProgress]) {
    const offer = await OfertaCurso.findByPk(enrollment.oferta_curso_id);
    const count = await Inscripcion.count({
      where: {
        oferta_curso_id: offer.id,
        estado: { [Op.in]: ['Pendiente', 'Activo', 'Completado'] }
      }
    });
    await offer.update({ inscritos_actuales: count });
  }

  if (!(await TransaccionPago.findOne({
    where: { inscripcion_id: completed.id, gateway: 'Local', estado: 'Completado' }
  }))) {
    await paymentService.processPayment({
      inscripcion_id: completed.id,
      monto: completed.precio_pagado,
      moneda: completed.moneda_pagado,
      gateway: 'Local',
      metodo_pago: 'Local'
    });
  }
  if (!(await Certificado.findOne({ where: { inscripcion_id: completed.id } }))) {
    await blockchainService.emitirCertificado(completed.id);
  } else if (!completed.certificado_emitido) {
    await completed.update({ certificado_emitido: true });
  }

  return { student, instructor, completed, inProgress };
}

async function run() {
  await verifySchema();
  const { countries, languages } = await seedCatalogs();
  const result = await seedAcademicData(countries, languages);
  console.log('Seeder EduChain completado (idempotente).');
  return result;
}

if (require.main === module) {
  run()
    .then(() => sequelize.close())
    .catch(async (error) => {
      console.error('Falló el seeder EduChain:', error);
      await sequelize.close();
      process.exitCode = 1;
    });
}

module.exports = { run, verifySchema };
