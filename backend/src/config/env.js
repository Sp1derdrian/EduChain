const path = require('path');
const dotenv = require('dotenv');

dotenv.config({ path: path.resolve(__dirname, '../../../.env') });
if (process.env.NODE_ENV !== 'production') {
  dotenv.config({ path: path.resolve(__dirname, '../../../.env.example') });
}

const port = Number(process.env.PORT || 3000);
const databasePort = Number(process.env.DB_PORT || 5432);

if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('PORT debe ser un puerto válido entre 1 y 65535.');
}

if (!Number.isInteger(databasePort) || databasePort < 1 || databasePort > 65535) {
  throw new Error('DB_PORT debe ser un puerto válido entre 1 y 65535.');
}

const nodeEnv = process.env.NODE_ENV || 'development';

if (nodeEnv === 'production'
  && (!process.env.JWT_SECRET
    || !process.env.BLOCKCHAIN_SIGNING_SECRET
    || process.env.JWT_SECRET.length < 32
    || process.env.BLOCKCHAIN_SIGNING_SECRET.length < 32
    || process.env.JWT_SECRET === 'cambia_esta_clave_secreta_super_segura_2026'
    || process.env.BLOCKCHAIN_SIGNING_SECRET === 'clave_firma_digital_certificados_2026')) {
  throw new Error('Configura JWT_SECRET y BLOCKCHAIN_SIGNING_SECRET seguros en producción.');
}

module.exports = Object.freeze({
  port,
  nodeEnv,
  appBaseUrl: process.env.APP_BASE_URL || 'http://localhost:3000',
  database: Object.freeze({
    host: process.env.DB_HOST || 'localhost',
    port: databasePort,
    name: process.env.DB_NAME || 'educhain_db',
    user: process.env.DB_USER || 'postgres',
    password: process.env.DB_PASSWORD || 'postgres_dev_password',
    dialect: process.env.DB_DIALECT || 'postgres'
  })
});
