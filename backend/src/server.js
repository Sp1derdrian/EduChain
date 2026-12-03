const app = require('./app');
const env = require('./config/env');
const { sequelize } = require('./models');

async function start() {
  await sequelize.authenticate();
  if (String(process.env.AUTO_SEED_ON_STARTUP).toLowerCase() === 'true') {
    await require('./seeders/seed').run();
  }
  const server = app.listen(env.port, () => {
    const baseUrl = env.appBaseUrl.replace(/\/+$/, '');
    const lines = [
      '+----------------------------------------------------------+',
      '| EduChain API lista                                      |',
      `| URL: ${baseUrl.padEnd(49)}|`
    ];
    if (env.nodeEnv !== 'production') {
      lines.push(
        '| Estudiante: estudiante@educhain.test / Estudiante123!   |',
        '| Instructor: instructor@educhain.test / Instructor123!   |'
      );
    }
    lines.push('+----------------------------------------------------------+');
    console.log(lines.join('\n'));
  });

  const shutdown = async () => {
    server.close(async () => {
      await sequelize.close();
      process.exit(0);
    });
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
}

start().catch((error) => {
  console.error('No se pudo iniciar EduChain API:', error);
  process.exitCode = 1;
});
