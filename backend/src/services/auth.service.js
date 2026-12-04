const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const {
  sequelize,
  Pais,
  Idioma,
  Usuario,
  Estudiante,
  Instructor,
  TokenSesion
} = require('../models');
const { registrarAuditoria } = require('../middlewares/audit.middleware');
const { HttpError } = require('../middlewares/error.middleware');
const { hashToken } = require('../middlewares/auth.middleware');

function safeUser(user) {
  const value = user.toJSON();
  delete value.hash_contrasena;
  return value;
}

function optionalText(value, field, maxLength) {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'string') {
    throw new HttpError(400, `${field} debe ser texto.`);
  }
  const normalized = value.trim();
  if (normalized.length > maxLength) {
    throw new HttpError(400, `${field} no puede superar ${maxLength} caracteres.`);
  }
  return normalized || null;
}

function requiredText(value, field, maxLength) {
  const normalized = optionalText(value, field, maxLength);
  if (!normalized) throw new HttpError(400, `${field} es obligatorio.`);
  return normalized;
}

function optionalDate(value) {
  if (value === undefined || value === null || value === '') return null;
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    throw new HttpError(400, 'fecha_nacimiento debe usar el formato YYYY-MM-DD.');
  }
  const date = new Date(`${value}T00:00:00.000Z`);
  if (Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== value) {
    throw new HttpError(400, 'fecha_nacimiento no es una fecha válida.');
  }
  if (value > new Date().toISOString().slice(0, 10)) {
    throw new HttpError(400, 'fecha_nacimiento no puede ser futura.');
  }
  return value;
}

function optionalUrl(value, field) {
  const normalized = optionalText(value, field, 10000);
  if (!normalized) return null;
  let url;
  try {
    url = new URL(normalized);
  } catch {
    throw new HttpError(400, `${field} debe ser una URL válida.`);
  }
  if (!['http:', 'https:'].includes(url.protocol)) {
    throw new HttpError(400, `${field} debe usar HTTP o HTTPS.`);
  }
  return normalized;
}

function positiveId(value, field) {
  const id = Number(value);
  if (!Number.isSafeInteger(id) || id < 1) {
    throw new HttpError(400, `${field} debe ser un entero positivo.`);
  }
  return id;
}

async function register(input, req) {
  const email = String(input.email || '').trim().toLowerCase();
  const password = String(input.password || '');
  const nombre = String(input.nombre || '').trim();
  const apellido = String(input.apellido || '').trim();
  const role = input.tipo_perfil || 'Estudiante';

  if (!email || email.length > 150 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)
    || !nombre || nombre.length > 100 || !apellido || apellido.length > 100
    || password.length < 8) {
    throw new HttpError(400, 'Email, nombre, apellido y una contraseña de al menos 8 caracteres son obligatorios.');
  }
  if (!['Estudiante', 'Instructor'].includes(role)) {
    throw new HttpError(400, 'tipo_perfil debe ser Estudiante o Instructor.');
  }
  const rounds = Number(process.env.BCRYPT_SALT_ROUNDS || 10);
  if (!Number.isInteger(rounds) || rounds < 4 || rounds > 15) {
    throw new Error('BCRYPT_SALT_ROUNDS debe ser un entero entre 4 y 15.');
  }

  const user = await sequelize.transaction(async (transaction) => {
    const created = await Usuario.create({
      email,
      hash_contrasena: await bcrypt.hash(password, rounds),
      nombre,
      apellido,
      pais_residencia_id: input.pais_residencia_id,
      idioma_preferido_id: input.idioma_preferido_id,
      telefono: optionalText(input.telefono, 'telefono', 30),
      fecha_nacimiento: optionalDate(input.fecha_nacimiento),
      genero: optionalText(input.genero, 'genero', 20),
      activo: true,
      email_verificado: false,
      email_confirmado: false
    }, { transaction });

    if (role === 'Estudiante') {
      await Estudiante.create({
        usuario_id: created.id,
        matricula: input.matricula || `EDU-${crypto.randomBytes(6).toString('hex').toUpperCase()}`,
        nivel_educativo: optionalText(input.nivel_educativo, 'nivel_educativo', 50),
        ocupacion: optionalText(input.ocupacion, 'ocupacion', 100),
        intereses: optionalText(input.intereses, 'intereses', 10000)
      }, { transaction });
    } else {
      await Instructor.create({
        usuario_id: created.id,
        especialidad: optionalText(input.especialidad, 'especialidad', 150),
        biografia: optionalText(input.biografia, 'biografia', 10000),
        curriculum_url: optionalUrl(input.curriculum_url, 'curriculum_url'),
        verificado: false
      }, { transaction });
    }
    return created;
  });

  await registrarAuditoria(req, 'Registro', {
    usuarioId: user.id,
    recursoAfectado: 'USUARIO',
    recursoId: user.id,
    detalles: { tipo_perfil: role }
  });
  return safeUser(user);
}

async function updateProfile(user, input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw new HttpError(400, 'El perfil debe enviarse como un objeto.');
  }

  const student = user.estudiante;
  const instructor = user.instructor;
  if (!student && !instructor) {
    throw new HttpError(400, 'No se encontró un perfil editable para el usuario.');
  }

  const roleFields = student
    ? ['nivel_educativo', 'ocupacion', 'intereses']
    : ['especialidad', 'biografia', 'curriculum_url'];
  const allowedFields = new Set([
    'nombre',
    'apellido',
    'pais_residencia_id',
    'idioma_preferido_id',
    'telefono',
    'fecha_nacimiento',
    'genero',
    ...roleFields
  ]);
  const unknownField = Object.keys(input).find((field) => !allowedFields.has(field));
  if (unknownField) throw new HttpError(400, `No se puede actualizar ${unknownField}.`);
  if (Object.keys(input).length === 0) {
    throw new HttpError(400, 'Envía al menos un campo para actualizar.');
  }

  const userValues = {};
  const profileValues = {};
  for (const field of ['nombre', 'apellido']) {
    if (Object.hasOwn(input, field)) {
      userValues[field] = requiredText(input[field], field, 100);
    }
  }
  if (Object.hasOwn(input, 'telefono')) {
    userValues.telefono = optionalText(input.telefono, 'telefono', 30);
  }
  if (Object.hasOwn(input, 'fecha_nacimiento')) {
    userValues.fecha_nacimiento = optionalDate(input.fecha_nacimiento);
  }
  if (Object.hasOwn(input, 'genero')) {
    userValues.genero = optionalText(input.genero, 'genero', 20);
  }
  if (Object.hasOwn(input, 'pais_residencia_id')) {
    userValues.pais_residencia_id = positiveId(input.pais_residencia_id, 'pais_residencia_id');
  }
  if (Object.hasOwn(input, 'idioma_preferido_id')) {
    userValues.idioma_preferido_id = positiveId(input.idioma_preferido_id, 'idioma_preferido_id');
  }

  const fieldLimits = student
    ? { nivel_educativo: 50, ocupacion: 100, intereses: 10000 }
    : { especialidad: 150, biografia: 10000 };
  for (const [field, maxLength] of Object.entries(fieldLimits)) {
    if (Object.hasOwn(input, field)) {
      profileValues[field] = optionalText(input[field], field, maxLength);
    }
  }
  if (Object.hasOwn(input, 'curriculum_url')) {
    profileValues.curriculum_url = optionalUrl(input.curriculum_url, 'curriculum_url');
  }

  const updated = await sequelize.transaction(async (transaction) => {
    if (userValues.pais_residencia_id !== undefined
      && !await Pais.findByPk(userValues.pais_residencia_id, { transaction })) {
      throw new HttpError(404, 'País no encontrado.');
    }
    if (userValues.idioma_preferido_id !== undefined
      && !await Idioma.findByPk(userValues.idioma_preferido_id, { transaction })) {
      throw new HttpError(404, 'Idioma no encontrado.');
    }
    if (Object.keys(userValues).length > 0) {
      await user.update(userValues, { transaction });
    }
    if (Object.keys(profileValues).length > 0) {
      await (student || instructor).update(profileValues, { transaction });
    }
    return Usuario.findByPk(user.id, {
      include: [
        { model: Estudiante, as: 'estudiante', required: false },
        { model: Instructor, as: 'instructor', required: false }
      ],
      transaction
    });
  });
  return safeUser(updated);
}

async function login(input, req) {
  const email = String(input.email || '').trim().toLowerCase();
  const user = await Usuario.findOne({
    where: { email },
    include: [
      { model: Estudiante, as: 'estudiante', required: false },
      { model: Instructor, as: 'instructor', required: false }
    ]
  });

  if (!user || !user.activo || !(await bcrypt.compare(String(input.password || ''), user.hash_contrasena))) {
    await registrarAuditoria(req, 'Login', {
      usuarioId: user ? user.id : null,
      recursoAfectado: 'USUARIO',
      exito: false,
      detalles: { email, motivo: 'Credenciales inválidas' }
    });
    throw new HttpError(401, 'Email o contraseña incorrectos.');
  }

  const secret = process.env.JWT_SECRET;
  if (!secret) throw new Error('JWT_SECRET no está configurado.');
  const expiresIn = process.env.JWT_EXPIRES_IN || '24h';
  const token = jwt.sign({}, secret, { subject: String(user.id), expiresIn });
  const decoded = jwt.decode(token);
  if (!decoded || typeof decoded.exp !== 'number') throw new Error('No se pudo determinar la expiración del token.');

  await sequelize.transaction(async (transaction) => {
    await user.update({ ultimo_acceso: new Date() }, { transaction });
    await TokenSesion.create({
      usuario_id: user.id,
      token_hash: hashToken(token),
      fecha_expiracion: new Date(decoded.exp * 1000),
      ip_origen: req.ip ? req.ip.slice(0, 45) : null,
      agente_usuario: req.get('user-agent') || null,
      revocado: false
    }, { transaction });
  });
  await registrarAuditoria(req, 'Login', {
    usuarioId: user.id,
    recursoAfectado: 'USUARIO',
    recursoId: user.id
  });

  return { token, usuario: safeUser(user) };
}

async function logout(userId, token, req) {
  const session = await TokenSesion.findOne({
    where: { usuario_id: userId, token_hash: hashToken(token), revocado: false }
  });
  if (session) {
    await session.update({ revocado: true, fecha_revocacion: new Date() });
  }
  await registrarAuditoria(req, 'Logout', {
    usuarioId: userId,
    recursoAfectado: 'TOKEN_SESION',
    recursoId: session ? session.id : null
  });
  return { logged_out: true };
}

module.exports = { register, updateProfile, login, logout, safeUser };
