const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const { Usuario, Estudiante, Instructor, TokenSesion } = require('../models');

function hashToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}

function authMiddleware(req, res, next) {
  const header = req.get('authorization') || '';
  const match = header.match(/^Bearer\s+(\S+)$/i);

  if (!match) {
    return res.status(401).json({ success: false, error: { message: 'Se requiere un token Bearer.' } });
  }

  const secret = process.env.JWT_SECRET;
  if (!secret) {
    return next(new Error('JWT_SECRET no está configurado.'));
  }

  let payload;
  try {
    payload = jwt.verify(match[1], secret);
  } catch (error) {
    return res.status(401).json({ success: false, error: { message: 'Token inválido o expirado.' } });
  }
  const userId = Number(payload.sub);
  if (!Number.isSafeInteger(userId) || userId < 1) {
    return res.status(401).json({ success: false, error: { message: 'Token inválido.' } });
  }

  Promise.resolve()
    .then(async () => {
      const tokenRecord = await TokenSesion.findOne({
        where: { usuario_id: userId, token_hash: hashToken(match[1]), revocado: false }
      });

      if (!tokenRecord || tokenRecord.fecha_expiracion <= new Date()) {
        return res.status(401).json({ success: false, error: { message: 'La sesión ya no es válida.' } });
      }

      const usuario = await Usuario.findByPk(userId, {
        attributes: { exclude: ['hash_contrasena'] },
        include: [
          { model: Estudiante, as: 'estudiante', required: false },
          { model: Instructor, as: 'instructor', required: false }
        ]
      });

      if (!usuario || !usuario.activo) {
        return res.status(401).json({ success: false, error: { message: 'El usuario no está disponible.' } });
      }

      req.user = usuario;
      req.authToken = match[1];
      next();
    })
    .catch(next);
}

module.exports = { authMiddleware, hashToken };
