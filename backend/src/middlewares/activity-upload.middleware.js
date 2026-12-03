const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const multer = require('multer');
const { HttpError } = require('./error.middleware');

const uploadDirectory = path.resolve(__dirname, '../../uploads/entregas');
const allowedExtensions = new Set([
  '.py', '.js', '.ts', '.jsx', '.tsx', '.sql', '.dart', '.java', '.c',
  '.cpp', '.cs', '.php', '.html', '.css', '.json', '.xml', '.yaml', '.yml',
  '.md', '.txt', '.pdf', '.zip'
]);

const upload = multer({
  storage: multer.diskStorage({
    destination(req, file, callback) {
      fs.mkdir(uploadDirectory, { recursive: true }, (error) => {
        callback(error, uploadDirectory);
      });
    },
    filename(req, file, callback) {
      const extension = path.extname(file.originalname).toLowerCase();
      const baseName = path.basename(file.originalname, path.extname(file.originalname))
        .replace(/[^a-zA-Z0-9_-]+/g, '_')
        .replace(/^_+|_+$/g, '')
        .slice(0, 60) || 'entrega';
      callback(null, `${crypto.randomUUID()}-${baseName}${extension}`);
    }
  }),
  limits: { fileSize: 10 * 1024 * 1024 },
  fileFilter(req, file, callback) {
    const extension = path.extname(file.originalname).toLowerCase();
    if (!allowedExtensions.has(extension)) {
      callback(new HttpError(400, 'La extensión del archivo no está permitida.'));
      return;
    }
    callback(null, true);
  }
});

const parseMultipart = upload.fields([
  { name: 'file', maxCount: 1 },
  { name: 'archivo', maxCount: 1 }
]);

function activityUpload(req, res, next) {
  parseMultipart(req, res, (error) => {
    if (error) {
      if (error instanceof multer.MulterError) {
        const status = error.code === 'LIMIT_FILE_SIZE' ? 413 : 400;
        next(new HttpError(
          status,
          error.code === 'LIMIT_FILE_SIZE'
            ? 'El archivo supera el límite de 10 MB.'
            : 'No se pudo procesar el archivo adjunto.'
        ));
        return;
      }
      next(error);
      return;
    }

    const files = [
      ...(req.files?.file || []),
      ...(req.files?.archivo || [])
    ];
    if (files.length > 1) {
      Promise.all(files.map((file) => fs.promises.unlink(file.path)))
        .then(() => next(new HttpError(400, 'Adjunta un solo archivo por actividad.')))
        .catch(next);
      return;
    }
    req.file = files[0];
    next();
  });
}

module.exports = { activityUpload };
