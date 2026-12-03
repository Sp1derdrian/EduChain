const { HttpError } = require('./error.middleware');

function instructorMiddleware(req, res, next) {
  if (!req.user || !req.user.instructor) {
    return next(new HttpError(403, 'Se requiere un perfil de instructor.'));
  }
  return next();
}

module.exports = { instructorMiddleware };
