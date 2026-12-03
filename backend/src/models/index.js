const { DataTypes } = require('sequelize');
const sequelize = require('../config/db');

const modelOptions = (tableName) => ({
  tableName: tableName.toLowerCase(),
  freezeTableName: true,
  underscored: true,
  timestamps: false
});

const define = (name, attributes) =>
  sequelize.define(name, attributes, modelOptions(name));

const Pais = define('PAIS', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  codigo_iso: { type: DataTypes.STRING(2), allowNull: false },
  nombre: { type: DataTypes.STRING(100), allowNull: false },
  idioma_oficial: DataTypes.STRING(50),
  moneda: DataTypes.STRING(10),
  formato_fecha: DataTypes.STRING(20),
  zona_horaria: DataTypes.STRING(50)
});

const Idioma = define('IDIOMA', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  codigo_iso: { type: DataTypes.STRING(5), allowNull: false },
  nombre: { type: DataTypes.STRING(50), allowNull: false },
  direccion_escritura: DataTypes.STRING(3)
});

const ConfiguracionLocal = define('CONFIGURACION_LOCAL', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  pais_id: { type: DataTypes.INTEGER, allowNull: false },
  clave_configuracion: { type: DataTypes.STRING(100), allowNull: false },
  valor: { type: DataTypes.TEXT, allowNull: false },
  tipo_dato: DataTypes.STRING(20),
  descripcion: DataTypes.TEXT,
  fecha_actualizacion: DataTypes.DATE
});

const Institucion = define('INSTITUCION', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  nombre: { type: DataTypes.STRING(150), allowNull: false },
  razon_social: DataTypes.STRING(150),
  registro_nacional: DataTypes.STRING(100),
  sitio_web: DataTypes.STRING(255),
  activa: DataTypes.BOOLEAN,
  fecha_creacion: DataTypes.DATE,
  pais_id: { type: DataTypes.INTEGER, allowNull: false }
});

const AcuerdoLegal = define('ACUERDO_LEGAL', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  nombre: { type: DataTypes.STRING(150), allowNull: false },
  tipo: DataTypes.STRING(50),
  numero_oficial: { type: DataTypes.STRING(100), allowNull: false },
  entidad_emisora: { type: DataTypes.STRING(150), allowNull: false },
  pais_id: { type: DataTypes.INTEGER, allowNull: false },
  documento_referencia: DataTypes.TEXT,
  vigente: DataTypes.BOOLEAN,
  fecha_emision: DataTypes.DATEONLY,
  fecha_vencimiento: DataTypes.DATEONLY,
  condiciones_especificas: DataTypes.TEXT
});

const Usuario = define('USUARIO', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  email: { type: DataTypes.STRING(150), allowNull: false, unique: true },
  email_verificado: DataTypes.BOOLEAN,
  hash_contrasena: { type: DataTypes.STRING(255), allowNull: false },
  nombre: { type: DataTypes.STRING(100), allowNull: false },
  apellido: { type: DataTypes.STRING(100), allowNull: false },
  fecha_nacimiento: DataTypes.DATEONLY,
  genero: DataTypes.STRING(20),
  numero_identificacion: DataTypes.STRING(50),
  pais_residencia_id: { type: DataTypes.INTEGER, allowNull: false },
  idioma_preferido_id: { type: DataTypes.INTEGER, allowNull: false },
  telefono: DataTypes.STRING(30),
  activo: DataTypes.BOOLEAN,
  email_confirmado: DataTypes.BOOLEAN,
  fecha_registro: DataTypes.DATE,
  ultimo_acceso: DataTypes.DATE,
  datos_biometricos_hash: DataTypes.TEXT
});

const Estudiante = define('ESTUDIANTE', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  usuario_id: { type: DataTypes.INTEGER, allowNull: false, unique: true },
  matricula: { type: DataTypes.STRING(50), unique: true },
  nivel_educativo: DataTypes.STRING(50),
  ocupacion: DataTypes.STRING(100),
  intereses: DataTypes.TEXT
});

const Instructor = define('INSTRUCTOR', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  usuario_id: { type: DataTypes.INTEGER, allowNull: false, unique: true },
  especialidad: DataTypes.STRING(150),
  biografia: DataTypes.TEXT,
  curriculum_url: DataTypes.TEXT,
  verificado: DataTypes.BOOLEAN
});

const Curso = define('CURSO', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  codigo_interno: { type: DataTypes.STRING(50), allowNull: false, unique: true },
  titulo: { type: DataTypes.STRING(200), allowNull: false },
  descripcion_general: DataTypes.TEXT,
  objetivos: DataTypes.TEXT,
  nivel: DataTypes.STRING(20),
  duracion_horas: DataTypes.INTEGER,
  creditos: DataTypes.INTEGER,
  idioma_imparticion_id: { type: DataTypes.INTEGER, allowNull: false },
  institucion_id: { type: DataTypes.INTEGER, allowNull: false },
  requiere_validacion_oficial: DataTypes.BOOLEAN,
  fecha_creacion: DataTypes.DATE,
  creado_por: DataTypes.INTEGER
});

const CursoAcuerdo = define('CURSO_ACUERDO', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  curso_id: { type: DataTypes.INTEGER, allowNull: false },
  acuerdo_legal_id: { type: DataTypes.INTEGER, allowNull: false },
  fecha_vinculacion: DataTypes.DATEONLY,
  vigente: DataTypes.BOOLEAN,
  notas: DataTypes.TEXT
});

const OfertaCurso = define('OFERTA_CURSO', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  curso_id: { type: DataTypes.INTEGER, allowNull: false },
  pais_id: { type: DataTypes.INTEGER, allowNull: false },
  idioma_oferta_id: { type: DataTypes.INTEGER, allowNull: false },
  moneda_precio: { type: DataTypes.STRING(10), allowNull: false },
  precio: { type: DataTypes.DECIMAL(12, 2), allowNull: false },
  precio_original: DataTypes.DECIMAL(12, 2),
  fecha_inicio: DataTypes.DATEONLY,
  fecha_fin: DataTypes.DATEONLY,
  capacidad_maxima: DataTypes.INTEGER,
  inscritos_actuales: DataTypes.INTEGER,
  activa: DataTypes.BOOLEAN,
  fecha_creacion: DataTypes.DATE
});

const Modulo = define('MODULO', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  curso_id: { type: DataTypes.INTEGER, allowNull: false },
  titulo: { type: DataTypes.STRING(150), allowNull: false },
  descripcion: DataTypes.TEXT,
  orden: { type: DataTypes.INTEGER, allowNull: false },
  duracion_estimada_minutos: DataTypes.INTEGER
});

const Actividad = define('ACTIVIDAD', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  modulo_id: { type: DataTypes.INTEGER, allowNull: false },
  titulo: { type: DataTypes.STRING(150), allowNull: false },
  descripcion: DataTypes.TEXT,
  tipo: DataTypes.STRING(30),
  orden: { type: DataTypes.INTEGER, allowNull: false },
  puntaje_maximo: DataTypes.INTEGER,
  tiempo_estimado_minutos: DataTypes.INTEGER,
  fecha_publicacion: DataTypes.DATEONLY,
  fecha_limite_entrega: DataTypes.DATEONLY,
  obligatoria: DataTypes.BOOLEAN,
  calificable: DataTypes.BOOLEAN
});

const RecursoMultimedia = define('RECURSO_MULTIMEDIA', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  actividad_id: { type: DataTypes.INTEGER, allowNull: false },
  tipo: DataTypes.STRING(20),
  url: { type: DataTypes.TEXT, allowNull: false },
  titulo: DataTypes.STRING(150),
  descripcion: DataTypes.TEXT,
  orden: DataTypes.INTEGER,
  formato: DataTypes.STRING(20),
  tamanio_bytes: DataTypes.BIGINT,
  hash_checksum: DataTypes.STRING(128)
});

const EvaluacionFinal = define('EVALUACION_FINAL', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  curso_id: { type: DataTypes.INTEGER, allowNull: false },
  titulo: { type: DataTypes.STRING(150), allowNull: false },
  descripcion: DataTypes.TEXT,
  puntaje_maximo: DataTypes.INTEGER,
  duracion_minutos: DataTypes.INTEGER,
  numero_intentos_permitidos: DataTypes.INTEGER,
  fecha_publicacion: DataTypes.DATEONLY,
  fecha_limite: DataTypes.DATEONLY,
  requiere_supervision: DataTypes.BOOLEAN
});

const Inscripcion = define('INSCRIPCION', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  estudiante_id: { type: DataTypes.INTEGER, allowNull: false },
  oferta_curso_id: { type: DataTypes.INTEGER, allowNull: false },
  estado: DataTypes.STRING(20),
  precio_pagado: { type: DataTypes.DECIMAL(12, 2), allowNull: false },
  moneda_pagado: { type: DataTypes.STRING(10), allowNull: false },
  fecha_inscripcion: DataTypes.DATEONLY,
  fecha_inicio_real: DataTypes.DATEONLY,
  fecha_completado: DataTypes.DATEONLY,
  progreso_porcentaje: DataTypes.INTEGER,
  calificacion_final: DataTypes.DECIMAL(5, 2),
  certificado_emitido: DataTypes.BOOLEAN,
  fecha_ultimo_acceso: DataTypes.DATE
});

const EntregaActividad = define('ENTREGA_ACTIVIDAD', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  inscripcion_id: { type: DataTypes.INTEGER, allowNull: false },
  actividad_id: { type: DataTypes.INTEGER, allowNull: false },
  respuesta_texto: DataTypes.TEXT,
  archivo_url: DataTypes.TEXT,
  estado: DataTypes.STRING(20),
  fecha_entrega: DataTypes.DATE,
  fecha_calificacion: DataTypes.DATE,
  puntaje_obtenido: DataTypes.DECIMAL(5, 2),
  retroalimentacion: DataTypes.TEXT,
  calificado_por: DataTypes.INTEGER
});

const IntentoEvaluacionFinal = define('INTENTO_EVALUACION_FINAL', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  inscripcion_id: { type: DataTypes.INTEGER, allowNull: false },
  evaluacion_final_id: { type: DataTypes.INTEGER, allowNull: false },
  numero_intento: { type: DataTypes.INTEGER, allowNull: false },
  fecha_inicio: DataTypes.DATE,
  fecha_fin: DataTypes.DATE,
  puntaje_obtenido: DataTypes.DECIMAL(5, 2),
  estado: DataTypes.STRING(20),
  respuestas_json: DataTypes.TEXT
});

const Certificado = define('CERTIFICADO', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  inscripcion_id: { type: DataTypes.INTEGER, allowNull: false, unique: true },
  numero_certificado: { type: DataTypes.STRING(100), allowNull: false, unique: true },
  hash_sha256: { type: DataTypes.STRING(64), allowNull: false },
  hash_algoritmo: DataTypes.STRING(20),
  blockchain_tx_id: DataTypes.STRING(128),
  blockchain_red: DataTypes.STRING(50),
  timestamp_blockchain: DataTypes.DATE,
  documento_url: { type: DataTypes.TEXT, allowNull: false },
  firma_digital: DataTypes.TEXT,
  autoridad_firmante: DataTypes.STRING(150),
  fecha_emision: DataTypes.DATEONLY,
  estado: DataTypes.STRING(20),
  motivo_revocacion: DataTypes.TEXT,
  fecha_revocacion: DataTypes.DATE,
  fecha_expiracion: DataTypes.DATEONLY,
  qr_code_data: DataTypes.TEXT,
  verificado_publicamente: DataTypes.BOOLEAN
});

const VerificacionCertificado = define('VERIFICACION_CERTIFICADO', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  certificado_id: { type: DataTypes.INTEGER, allowNull: false },
  ip_verificador: DataTypes.STRING(45),
  agente_usuario: DataTypes.TEXT,
  fecha_verificacion: DataTypes.DATE,
  resultado_valido: { type: DataTypes.BOOLEAN, allowNull: false },
  metodo_verificacion: DataTypes.STRING(50)
});

const TransaccionPago = define('TRANSACCION_PAGO', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  inscripcion_id: { type: DataTypes.INTEGER, allowNull: false },
  id_transaccion_gateway: { type: DataTypes.STRING(150), allowNull: false },
  gateway: DataTypes.STRING(50),
  monto: { type: DataTypes.DECIMAL(12, 2), allowNull: false },
  moneda: { type: DataTypes.STRING(10), allowNull: false },
  metodo_pago: DataTypes.STRING(50),
  estado: DataTypes.STRING(20),
  fecha_transaccion: DataTypes.DATE,
  ultimos_digitos_tarjeta: DataTypes.STRING(19),
  tipo_tarjeta: DataTypes.STRING(20),
  codigo_autorizacion: DataTypes.STRING(100),
  metadata_adicional: DataTypes.TEXT,
  pci_compliant: DataTypes.BOOLEAN
});

const AuditoriaSeguridad = define('AUDITORIA_SEGURIDAD', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  usuario_id: DataTypes.INTEGER,
  accion: { type: DataTypes.STRING(100), allowNull: false },
  recurso_afectado: DataTypes.STRING(100),
  recurso_id: DataTypes.INTEGER,
  ip_origen: DataTypes.STRING(45),
  agente_usuario: DataTypes.TEXT,
  fecha_hora: DataTypes.DATE,
  exito: DataTypes.BOOLEAN,
  detalles: DataTypes.TEXT
});

const TokenSesion = define('TOKEN_SESION', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  usuario_id: { type: DataTypes.INTEGER, allowNull: false },
  token_hash: { type: DataTypes.STRING(255), allowNull: false },
  fecha_creacion: DataTypes.DATE,
  fecha_expiracion: { type: DataTypes.DATE, allowNull: false },
  ip_origen: DataTypes.STRING(45),
  agente_usuario: DataTypes.TEXT,
  revocado: DataTypes.BOOLEAN,
  fecha_revocacion: DataTypes.DATE
});

Pais.hasMany(ConfiguracionLocal, { foreignKey: 'pais_id', as: 'configuraciones' });
ConfiguracionLocal.belongsTo(Pais, { foreignKey: 'pais_id', as: 'pais' });
Pais.hasMany(Institucion, { foreignKey: 'pais_id', as: 'instituciones' });
Institucion.belongsTo(Pais, { foreignKey: 'pais_id', as: 'pais' });
Pais.hasMany(AcuerdoLegal, { foreignKey: 'pais_id', as: 'acuerdosLegales' });
AcuerdoLegal.belongsTo(Pais, { foreignKey: 'pais_id', as: 'pais' });
Pais.hasMany(Usuario, { foreignKey: 'pais_residencia_id', as: 'usuarios' });
Usuario.belongsTo(Pais, { foreignKey: 'pais_residencia_id', as: 'paisResidencia' });
Idioma.hasMany(Usuario, { foreignKey: 'idioma_preferido_id', as: 'usuarios' });
Usuario.belongsTo(Idioma, { foreignKey: 'idioma_preferido_id', as: 'idiomaPreferido' });
Idioma.hasMany(Curso, { foreignKey: 'idioma_imparticion_id', as: 'cursos' });
Curso.belongsTo(Idioma, { foreignKey: 'idioma_imparticion_id', as: 'idiomaImparticion' });
Usuario.hasOne(Estudiante, { foreignKey: 'usuario_id', as: 'estudiante' });
Estudiante.belongsTo(Usuario, { foreignKey: 'usuario_id', as: 'usuario' });
Usuario.hasOne(Instructor, { foreignKey: 'usuario_id', as: 'instructor' });
Instructor.belongsTo(Usuario, { foreignKey: 'usuario_id', as: 'usuario' });
Institucion.hasMany(Curso, { foreignKey: 'institucion_id', as: 'cursos' });
Curso.belongsTo(Institucion, { foreignKey: 'institucion_id', as: 'institucion' });
Usuario.hasMany(Curso, { foreignKey: 'creado_por', as: 'cursosCreados' });
Curso.belongsTo(Usuario, { foreignKey: 'creado_por', as: 'creador' });
Curso.hasMany(CursoAcuerdo, { foreignKey: 'curso_id', as: 'acuerdosVinculados' });
CursoAcuerdo.belongsTo(Curso, { foreignKey: 'curso_id', as: 'curso' });
AcuerdoLegal.hasMany(CursoAcuerdo, { foreignKey: 'acuerdo_legal_id', as: 'cursosVinculados' });
CursoAcuerdo.belongsTo(AcuerdoLegal, { foreignKey: 'acuerdo_legal_id', as: 'acuerdoLegal' });
Curso.hasMany(OfertaCurso, { foreignKey: 'curso_id', as: 'ofertas' });
OfertaCurso.belongsTo(Curso, { foreignKey: 'curso_id', as: 'curso' });
Pais.hasMany(OfertaCurso, { foreignKey: 'pais_id', as: 'ofertas' });
OfertaCurso.belongsTo(Pais, { foreignKey: 'pais_id', as: 'pais' });
Idioma.hasMany(OfertaCurso, { foreignKey: 'idioma_oferta_id', as: 'ofertas' });
OfertaCurso.belongsTo(Idioma, { foreignKey: 'idioma_oferta_id', as: 'idiomaOferta' });
Curso.hasMany(Modulo, { foreignKey: 'curso_id', as: 'modulos' });
Modulo.belongsTo(Curso, { foreignKey: 'curso_id', as: 'curso' });
Modulo.hasMany(Actividad, { foreignKey: 'modulo_id', as: 'actividades' });
Actividad.belongsTo(Modulo, { foreignKey: 'modulo_id', as: 'modulo' });
Actividad.hasMany(RecursoMultimedia, { foreignKey: 'actividad_id', as: 'recursos' });
RecursoMultimedia.belongsTo(Actividad, { foreignKey: 'actividad_id', as: 'actividad' });
Curso.hasMany(EvaluacionFinal, { foreignKey: 'curso_id', as: 'evaluacionesFinales' });
EvaluacionFinal.belongsTo(Curso, { foreignKey: 'curso_id', as: 'curso' });
Estudiante.hasMany(Inscripcion, { foreignKey: 'estudiante_id', as: 'inscripciones' });
Inscripcion.belongsTo(Estudiante, { foreignKey: 'estudiante_id', as: 'estudiante' });
OfertaCurso.hasMany(Inscripcion, { foreignKey: 'oferta_curso_id', as: 'inscripciones' });
Inscripcion.belongsTo(OfertaCurso, { foreignKey: 'oferta_curso_id', as: 'oferta' });
Inscripcion.hasMany(EntregaActividad, { foreignKey: 'inscripcion_id', as: 'entregas' });
EntregaActividad.belongsTo(Inscripcion, { foreignKey: 'inscripcion_id', as: 'inscripcion' });
Actividad.hasMany(EntregaActividad, { foreignKey: 'actividad_id', as: 'entregas' });
EntregaActividad.belongsTo(Actividad, { foreignKey: 'actividad_id', as: 'actividad' });
Usuario.hasMany(EntregaActividad, { foreignKey: 'calificado_por', as: 'entregasCalificadas' });
EntregaActividad.belongsTo(Usuario, { foreignKey: 'calificado_por', as: 'calificador' });
Inscripcion.hasMany(IntentoEvaluacionFinal, { foreignKey: 'inscripcion_id', as: 'intentosEvaluacion' });
IntentoEvaluacionFinal.belongsTo(Inscripcion, { foreignKey: 'inscripcion_id', as: 'inscripcion' });
EvaluacionFinal.hasMany(IntentoEvaluacionFinal, { foreignKey: 'evaluacion_final_id', as: 'intentos' });
IntentoEvaluacionFinal.belongsTo(EvaluacionFinal, { foreignKey: 'evaluacion_final_id', as: 'evaluacionFinal' });
Inscripcion.hasOne(Certificado, { foreignKey: 'inscripcion_id', as: 'certificado' });
Certificado.belongsTo(Inscripcion, { foreignKey: 'inscripcion_id', as: 'inscripcion' });
Certificado.hasMany(VerificacionCertificado, { foreignKey: 'certificado_id', as: 'verificaciones' });
VerificacionCertificado.belongsTo(Certificado, { foreignKey: 'certificado_id', as: 'certificado' });
Inscripcion.hasMany(TransaccionPago, { foreignKey: 'inscripcion_id', as: 'transaccionesPago' });
TransaccionPago.belongsTo(Inscripcion, { foreignKey: 'inscripcion_id', as: 'inscripcion' });
Usuario.hasMany(AuditoriaSeguridad, { foreignKey: 'usuario_id', as: 'eventosAuditoria' });
AuditoriaSeguridad.belongsTo(Usuario, { foreignKey: 'usuario_id', as: 'usuario' });
Usuario.hasMany(TokenSesion, { foreignKey: 'usuario_id', as: 'tokensSesion' });
TokenSesion.belongsTo(Usuario, { foreignKey: 'usuario_id', as: 'usuario' });

module.exports = {
  sequelize,
  Pais,
  Idioma,
  ConfiguracionLocal,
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
  IntentoEvaluacionFinal,
  Certificado,
  VerificacionCertificado,
  TransaccionPago,
  AuditoriaSeguridad,
  TokenSesion
};
