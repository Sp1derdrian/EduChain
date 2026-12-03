const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const path = require('path');
const { auditMiddleware } = require('./middlewares/audit.middleware');
const { errorMiddleware } = require('./middlewares/error.middleware');

const app = express();
const uploadsDirectory = path.resolve(__dirname, '../uploads');
app.disable('x-powered-by');
app.use(helmet());
app.use(cors());
app.use(express.json({ limit: '1mb' }));
app.use(auditMiddleware);
app.use('/uploads', express.static(uploadsDirectory, {
  index: false,
  setHeaders(res) {
    res.setHeader('Content-Type', 'application/octet-stream');
    res.setHeader('Content-Disposition', 'attachment');
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Content-Security-Policy', "default-src 'none'; sandbox");
  }
}));

app.get('/health', (req, res) => {
  res.json({ success: true, data: { status: 'ok' } });
});
app.use('/api/auth', require('./routes/auth.routes'));
app.use('/api/cursos', require('./routes/cursos.routes'));
app.use('/api/ofertas', require('./routes/ofertas.routes'));
app.use('/api/inscripciones', require('./routes/inscripciones.routes'));
app.use('/api/certificados', require('./routes/certificados.routes'));
app.use('/api/analytics', require('./routes/analytics.routes'));
app.use('/api/catalogos', require('./routes/catalogos.routes'));
app.use('/api/instructor', require('./routes/instructor.routes'));

app.use((req, res) => {
  res.status(404).json({ success: false, error: { message: 'Ruta no encontrada.' } });
});
app.use(errorMiddleware);

module.exports = app;
