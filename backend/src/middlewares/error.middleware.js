const { ValidationError, UniqueConstraintError, ForeignKeyConstraintError } = require('sequelize');

class HttpError extends Error {
  constructor(status, message, details) {
    super(message);
    this.name = 'HttpError';
    this.status = status;
    this.details = details;
  }
}

function errorMiddleware(error, req, res, next) {
  if (res.headersSent) return next(error);

  let status = error.status || 500;
  let message = error.message || 'Error interno del servidor.';

  if (error instanceof UniqueConstraintError) {
    status = 409;
    message = 'El recurso ya existe.';
  } else if (error instanceof ForeignKeyConstraintError) {
    status = 400;
    message = 'Una referencia relacionada no existe.';
  } else if (error instanceof ValidationError) {
    status = 400;
    message = 'Los datos enviados no son válidos.';
  }

  if (status >= 500) {
    console.error(error);
    if (process.env.NODE_ENV === 'production') message = 'Error interno del servidor.';
  }

  res.status(status).json({
    success: false,
    error: {
      message,
      ...(error.details ? { details: error.details } : {})
    }
  });
}

module.exports = { errorMiddleware, HttpError };
