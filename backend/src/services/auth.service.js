const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const { sequelize, Usuario, Estudiante, Instructor, TokenSesion } = require('../models');
const { registrarAuditoria } = require('../middlewares/audit.middleware');
const { HttpError } = require('../middlewares/error.middleware');
const { hashToken } = require('../middlewares/auth.middleware');

function safeUser(user) {
  const value = user.toJSON();
  delete value.hash_contrasena;
  return value;
}

async function register(input, req) {
  const email = String(input.email || '').trim().toLowerCase();
  const password = String(input.password || '');
  const nombre = String(input.nombre || '').trim();
  const apellido = String(input.apellido || '').trim();
  const role = input.tipo_perfil || 'Estudiante';

  if (!email || email.length > 150 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)
    || !nombre || !apellido || password.length < 8) {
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
      telefono: input.telefono || null,
      activo: true,
      email_verificado: false,
      email_confirmado: false
    }, { transaction });

    if (role === 'Estudiante') {
      await Estudiante.create({
        usuario_id: created.id,
        matricula: input.matricula || `EDU-${crypto.randomBytes(6).toString('hex').toUpperCase()}`,
        nivel_educativo: input.nivel_educativo || null,
        ocupacion: input.ocupacion || null,
        intereses: input.intereses || null
      }, { transaction });
    } else {
      await Instructor.create({
        usuario_id: created.id,
        especialidad: input.especialidad || null,
        biografia: input.biografia || null,
        curriculum_url: input.curriculum_url || null,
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

module.exports = { register, login, logout, safeUser };
