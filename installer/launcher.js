'use strict';

const crypto = require('crypto');
const fs = require('fs');
const http = require('http');
const net = require('net');
const path = require('path');
const { spawn, spawnSync } = require('child_process');

const appRoot = path.resolve(__dirname, '..');
const runtimePath = path.join(appRoot, 'runtime', 'node.exe');
const postgresBin = path.join(appRoot, 'postgresql', 'bin');
const postgresData = path.join(
  process.env.LOCALAPPDATA || path.join(require('os').homedir(), 'AppData', 'Local'),
  'EduChain',
  'postgres-data'
);
const dataRoot = path.dirname(postgresData);
const settingsPath = path.join(dataRoot, 'settings.json');
const logRoot = path.join(dataRoot, 'logs');
const webRoot = path.join(appRoot, 'mobile', 'web');
const ports = Object.freeze({ postgres: 5432, api: 3000, web: 8080 });
const pipeSuffix = crypto.createHash('sha256')
  .update(dataRoot.toLowerCase())
  .digest('hex')
  .slice(0, 16);
const controlPipe = `\\\\.\\pipe\\educhain-${pipeSuffix}`;

let backendProcess;
let staticServer;
let controlServer;
let shuttingDown = false;
let isReady = false;
let pendingOpen = false;

function log(message) {
  fs.mkdirSync(logRoot, { recursive: true });
  fs.appendFileSync(
    path.join(logRoot, 'launcher.log'),
    `[${new Date().toISOString()}] ${message}\n`,
    'utf8'
  );
}

function loadSettings(create) {
  fs.mkdirSync(dataRoot, { recursive: true });
  if (fs.existsSync(settingsPath)) {
    try {
      const settings = JSON.parse(fs.readFileSync(settingsPath, 'utf8'));
      if (!settings.database
        || !/^[a-z][a-z0-9_]*$/.test(settings.database.name)
        || !/^[a-z][a-z0-9_]*$/.test(settings.database.user)
        || typeof settings.database.password !== 'string'
        || settings.database.password.length < 32
        || typeof settings.jwtSecret !== 'string'
        || settings.jwtSecret.length < 32
        || typeof settings.blockchainSigningSecret !== 'string'
        || settings.blockchainSigningSecret.length < 32) {
        throw new Error('La configuración local no tiene el formato esperado.');
      }
      return settings;
    } catch (error) {
      throw new Error(`No se puede leer ${settingsPath}: ${error.message}`);
    }
  }

  if (!create) {
    throw new Error('No existe la configuración local. Ejecuta nuevamente el instalador.');
  }
  if (fs.existsSync(path.join(postgresData, 'PG_VERSION'))) {
    throw new Error(
      `Existe una base PostgreSQL pero falta ${settingsPath}. ` +
      'No se sobrescribió la configuración ni los datos existentes.'
    );
  }

  const settings = {
    database: {
      name: 'educhain_db',
      user: 'educhain',
      password: crypto.randomBytes(32).toString('hex')
    },
    jwtSecret: crypto.randomBytes(48).toString('hex'),
    blockchainSigningSecret: crypto.randomBytes(48).toString('hex')
  };
  const temporaryPath = `${settingsPath}.${process.pid}.tmp`;
  fs.writeFileSync(temporaryPath, `${JSON.stringify(settings, null, 2)}\n`, {
    encoding: 'utf8',
    flag: 'wx'
  });
  fs.renameSync(temporaryPath, settingsPath);
  return settings;
}

function applicationEnvironment(settings) {
  return {
    ...process.env,
    NODE_ENV: 'production',
    PORT: String(ports.api),
    APP_BASE_URL: `http://127.0.0.1:${ports.api}`,
    DB_HOST: '127.0.0.1',
    DB_PORT: String(ports.postgres),
    DB_NAME: settings.database.name,
    DB_USER: settings.database.user,
    DB_PASSWORD: settings.database.password,
    DB_DIALECT: 'postgres',
    AUTO_SEED_ON_STARTUP: 'false',
    JWT_SECRET: settings.jwtSecret,
    JWT_EXPIRES_IN: '24h',
    BCRYPT_SALT_ROUNDS: '10',
    BLOCKCHAIN_MODE: 'local_ledger',
    BLOCKCHAIN_NETWORK: 'Hyperledger',
    BLOCKCHAIN_SIGNING_SECRET: settings.blockchainSigningSecret,
    CERTIFICATE_VERIFY_BASE_URL:
      `http://127.0.0.1:${ports.api}/api/certificados/verificar`,
    PAYMENT_MODE: 'sandbox'
  };
}

function runProcess(executable, args, options) {
  const logPath = path.join(logRoot, options.logName || 'setup.log');
  const captureOutput = options.captureOutput !== false;
  fs.mkdirSync(logRoot, { recursive: true });
  return new Promise((resolve, reject) => {
    let output = '';
    const child = spawn(executable, args, {
      cwd: options.cwd || appRoot,
      env: options.env || process.env,
      windowsHide: true,
      stdio: captureOutput ? ['ignore', 'pipe', 'pipe'] : 'ignore'
    });
    if (captureOutput) {
      const collect = (chunk) => {
        const text = chunk.toString();
        output = `${output}${text}`.slice(-12000);
        fs.appendFileSync(logPath, text, 'utf8');
      };
      child.stdout.on('data', collect);
      child.stderr.on('data', collect);
    }
    child.once('error', (error) => reject(error));
    child.once('close', (code) => {
      if (code === 0) {
        resolve(output);
      } else {
        reject(new Error(
          `${path.basename(executable)} terminó con código ${code}.\n` +
          `${output.trim()}\nRegistro: ${logPath}`
        ));
      }
    });
  });
}

function isPortAvailable(port, host) {
  return new Promise((resolve, reject) => {
    const server = net.createServer();
    server.once('error', (error) => {
      if (error.code === 'EADDRINUSE' || error.code === 'EACCES') {
        resolve(false);
      } else if (error.code === 'EADDRNOTAVAIL' || error.code === 'EAFNOSUPPORT') {
        resolve(true);
      } else {
        reject(error);
      }
    });
    server.listen({ host: host || '127.0.0.1', port, exclusive: true }, () => {
      server.close((error) => error ? reject(error) : resolve(true));
    });
  });
}

async function assertPortsAvailable(requiredPorts) {
  const occupied = [];
  for (const [label, port] of requiredPorts) {
    const ipv4Available = await isPortAvailable(port, '127.0.0.1');
    const ipv6Available = await isPortAvailable(port, '::1');
    if (!ipv4Available || !ipv6Available) occupied.push(`${port} (${label})`);
  }
  if (occupied.length) {
    throw new Error(
      `Los puertos requeridos están ocupados: ${occupied.join(', ')}. ` +
      'Cierra las aplicaciones que los utilizan y vuelve a intentarlo. ' +
      'EduChain no se conectará a servicios ajenos.'
    );
  }
}

function postgresExecutable(name) {
  return path.join(postgresBin, `${name}.exe`);
}

function postgresIsRunning() {
  const result = spawnSync(
    postgresExecutable('pg_ctl'),
    ['status', '-D', postgresData],
    { windowsHide: true, encoding: 'utf8' }
  );
  return result.status === 0;
}

async function startPostgres() {
  if (postgresIsRunning()) return;
  if (!fs.existsSync(path.join(postgresData, 'PG_VERSION'))) {
    throw new Error('No se encontró la base local. Ejecuta nuevamente el instalador para repararla.');
  }
  if (!(await isPortAvailable(ports.postgres, '127.0.0.1'))
    || !(await isPortAvailable(ports.postgres, '::1'))) {
    throw new Error(
      `El puerto ${ports.postgres} está ocupado. Detén el otro PostgreSQL; ` +
      'EduChain utiliza una instancia separada y no reutiliza bases existentes.'
    );
  }
  log('Iniciando PostgreSQL local.');
  await runProcess(
    postgresExecutable('pg_ctl'),
    [
      'start', '-D', postgresData,
      '-l', path.join(logRoot, 'postgresql.log'),
      '-o', `-h 127.0.0.1 -p ${ports.postgres}`,
      '-w', '-t', '30'
    ],
    { logName: 'postgresql.log', captureOutput: false }
  );
  log('PostgreSQL local está aceptando conexiones.');
}

async function stopPostgres() {
  if (!postgresIsRunning()) return;
  await runProcess(
    postgresExecutable('pg_ctl'),
    ['stop', '-D', postgresData, '-m', 'fast', '-w', '-t', '30'],
    { logName: 'postgres-stop.log' }
  );
}

async function initializeAndSeed() {
  log('Verificando disponibilidad de los puertos requeridos.');
  await assertPortsAvailable([
    ['PostgreSQL', ports.postgres],
    ['API', ports.api],
    ['Flutter Web', ports.web]
  ]);
  fs.mkdirSync(logRoot, { recursive: true });
  const settings = loadSettings(true);
  const environment = applicationEnvironment(settings);
  const clusterExists = fs.existsSync(path.join(postgresData, 'PG_VERSION'));

  if (!clusterExists) {
    log('Inicializando el cluster PostgreSQL local.');
    fs.mkdirSync(postgresData, { recursive: true });
    const passwordFile = path.join(dataRoot, `initdb-${process.pid}.txt`);
    fs.writeFileSync(passwordFile, `${settings.database.password}\n`, 'utf8');
    try {
      await runProcess(
        postgresExecutable('initdb'),
        [
          '-D', postgresData,
          '--username', settings.database.user,
          '--pwfile', passwordFile,
          '--auth', 'scram-sha-256',
          '--encoding', 'UTF8'
        ],
        { logName: 'setup.log' }
      );
    } finally {
      if (fs.existsSync(passwordFile)) fs.unlinkSync(passwordFile);
    }
  }

  try {
    await startPostgres();
    log('Comprobando la base de datos de EduChain.');
    const databaseEnvironment = {
      ...environment,
      PGPASSWORD: settings.database.password
    };
    const databaseExists = await runProcess(
      postgresExecutable('psql'),
      [
        '--no-psqlrc',
        '--tuples-only',
        '--no-align',
        '--host', '127.0.0.1',
        '--port', String(ports.postgres),
        '--username', settings.database.user,
        '--dbname', 'postgres',
        '--command',
        `SELECT 1 FROM pg_database WHERE datname = '${settings.database.name}'`
      ],
      { env: databaseEnvironment, logName: 'setup.log' }
    );
    if (databaseExists.trim() !== '1') {
      log('Creando la base de datos de EduChain.');
      await runProcess(
        postgresExecutable('createdb'),
        [
          '--host', '127.0.0.1',
          '--port', String(ports.postgres),
          '--username', settings.database.user,
          settings.database.name
        ],
        { env: databaseEnvironment, logName: 'setup.log' }
      );
    }
    log('Ejecutando el seeder de demostración.');
    await runProcess(
      runtimePath,
      [path.join(appRoot, 'backend', 'src', 'seeders', 'seed.js')],
      { env: environment, logName: 'setup.log' }
    );
    log('La base local y los datos de demostración se prepararon correctamente.');
  } finally {
    if (postgresIsRunning()) await stopPostgres();
  }
}

function appendChildLog(child, name) {
  const file = fs.createWriteStream(path.join(logRoot, name), { flags: 'a' });
  child.stdout.pipe(file, { end: false });
  child.stderr.pipe(file, { end: false });
  child.once('close', () => file.end());
}

function requestHealth() {
  return new Promise((resolve, reject) => {
    const request = http.get(
      `http://127.0.0.1:${ports.api}/health`,
      { timeout: 1000 },
      (response) => {
        let body = '';
        response.setEncoding('utf8');
        response.on('data', (chunk) => { body += chunk; });
        response.on('end', () => {
          if (response.statusCode !== 200 || !body.includes('"status":"ok"')) {
            reject(new Error('La API no respondió correctamente en /health.'));
          } else {
            resolve();
          }
        });
      }
    );
    request.once('timeout', () => request.destroy(new Error('Tiempo de espera agotado.')));
    request.once('error', reject);
  });
}

async function waitForApi(timeout) {
  const deadline = Date.now() + timeout;
  let lastError;
  while (Date.now() < deadline) {
    try {
      await requestHealth();
      return;
    } catch (error) {
      lastError = error;
      await new Promise((resolve) => setTimeout(resolve, 300));
    }
  }
  throw new Error(`La API no inició. ${lastError ? lastError.message : ''}`);
}

function mimeType(filePath) {
  const extension = path.extname(filePath).toLowerCase();
  return ({
    '.css': 'text/css; charset=utf-8',
    '.html': 'text/html; charset=utf-8',
    '.ico': 'image/x-icon',
    '.js': 'text/javascript; charset=utf-8',
    '.json': 'application/json; charset=utf-8',
    '.manifest': 'application/manifest+json',
    '.png': 'image/png',
    '.svg': 'image/svg+xml',
    '.ttf': 'font/ttf',
    '.wasm': 'application/wasm',
    '.webmanifest': 'application/manifest+json',
    '.woff': 'font/woff',
    '.woff2': 'font/woff2'
  })[extension] || 'application/octet-stream';
}

function startStaticServer() {
  if (!fs.existsSync(path.join(webRoot, 'index.html'))) {
    throw new Error(`No se encontró la compilación Flutter Web en ${webRoot}.`);
  }
  return http.createServer((request, response) => {
    if (!['GET', 'HEAD'].includes(request.method)) {
      response.writeHead(405, { Allow: 'GET, HEAD' }).end();
      return;
    }
    let requestedPath;
    try {
      requestedPath = decodeURIComponent(new URL(request.url, 'http://localhost').pathname);
    } catch {
      response.writeHead(400).end();
      return;
    }
    const candidate = path.resolve(webRoot, `.${requestedPath}`);
    const relative = path.relative(webRoot, candidate);
    if (relative === '..' || relative.startsWith(`..${path.sep}`) || path.isAbsolute(relative)) {
      response.writeHead(403).end();
      return;
    }
    let filePath = candidate;
    try {
      if (fs.existsSync(filePath) && fs.statSync(filePath).isDirectory()) {
        filePath = path.join(filePath, 'index.html');
      }
      if (!fs.existsSync(filePath) && !path.extname(requestedPath)) {
        filePath = path.join(webRoot, 'index.html');
      }
      if (!fs.existsSync(filePath) || !fs.statSync(filePath).isFile()) {
        response.writeHead(404).end();
        return;
      }
      response.writeHead(200, {
        'Content-Type': mimeType(filePath),
        'Cache-Control': 'no-cache',
        'X-Content-Type-Options': 'nosniff'
      });
      if (request.method === 'HEAD') {
        response.end();
      } else {
        fs.createReadStream(filePath).pipe(response);
      }
    } catch (error) {
      log(`Error sirviendo ${requestedPath}: ${error.message}`);
      if (!response.headersSent) response.writeHead(500);
      response.end();
    }
  }).listen(ports.web, '127.0.0.1');
}

function openBrowser() {
  const url = `http://127.0.0.1:${ports.web}`;
  const child = spawn('cmd.exe', ['/c', 'start', '', url], {
    windowsHide: true,
    stdio: 'ignore'
  });
  child.once('error', (error) => log(`No se pudo abrir el navegador: ${error.message}`));
  child.unref();
}

function notifyError(message) {
  const safeMessage = message.replace(/'/g, "''").replace(/[\r\n]+/g, ' ');
  const command = [
    'Add-Type -AssemblyName System.Windows.Forms;',
    `[System.Windows.Forms.MessageBox]::Show('${safeMessage}', 'EduChain') | Out-Null`
  ].join(' ');
  const child = spawn('powershell.exe', ['-NoProfile', '-Command', command], {
    windowsHide: true,
    stdio: 'ignore'
  });
  child.unref();
}

function waitForChildExit(child, timeout) {
  if (!child || child.exitCode !== null) return Promise.resolve();
  return new Promise((resolve) => {
    const timer = setTimeout(resolve, timeout);
    child.once('close', () => {
      clearTimeout(timer);
      resolve();
    });
    child.kill();
  });
}

function sendControl(command) {
  return new Promise((resolve) => {
    const socket = net.createConnection(controlPipe);
    const timer = setTimeout(() => {
      socket.destroy();
      resolve(false);
    }, 1000);
    socket.once('connect', () => {
      socket.write(`${command}\n`);
      socket.end();
      clearTimeout(timer);
      resolve(true);
    });
    socket.once('error', () => {
      clearTimeout(timer);
      resolve(false);
    });
  });
}

function createControlServer() {
  return net.createServer((socket) => {
    let command = '';
    socket.setEncoding('utf8');
    socket.on('data', (chunk) => {
      command += chunk;
      if (!command.includes('\n')) return;
      if (command.trim() === 'open') {
        if (isReady) openBrowser();
        else pendingOpen = true;
        socket.end('ok\n');
      } else if (command.trim() === 'stop') {
        socket.end('stopping\n');
        void shutdown().catch((error) => {
          log(`Error durante el cierre: ${error.message}`);
          notifyError(`No se pudo cerrar completamente EduChain. Revisa ${logRoot}.`);
        });
      } else if (command.trim() === 'status') {
        socket.end(`${shuttingDown ? 'stopping' : 'running'}\n`);
      } else {
        socket.end('unknown command\n');
      }
    });
  });
}

async function closeServer(server) {
  if (!server || !server.listening) return;
  await new Promise((resolve) => server.close(resolve));
}

async function shutdown() {
  if (shuttingDown) return;
  shuttingDown = true;
  isReady = false;
  await closeServer(staticServer);
  await waitForChildExit(backendProcess, 5000);
  let stopError;
  try {
    await stopPostgres();
  } catch (error) {
    log(`Error deteniendo PostgreSQL: ${error.message}`);
    stopError = error;
  }
  await closeServer(controlServer);
  log('EduChain se detuvo.');
  if (stopError) throw stopError;
}

async function startServices(options) {
  const settings = loadSettings(false);
  await assertPortsAvailable([
    ['API', ports.api],
    ['Flutter Web', ports.web]
  ]);
  const databaseAlreadyRunning = postgresIsRunning();
  if (!databaseAlreadyRunning
    && (!(await isPortAvailable(ports.postgres, '127.0.0.1'))
      || !(await isPortAvailable(ports.postgres, '::1')))) {
    throw new Error(
      `El puerto ${ports.postgres} está ocupado por otro proceso. ` +
      'Cierra ese servicio para iniciar la base local de EduChain.'
    );
  }

  if (options.control !== false) {
    controlServer = createControlServer();
    await new Promise((resolve, reject) => {
      controlServer.once('error', reject);
      controlServer.listen(controlPipe, resolve);
    });
  }

  try {
    await startPostgres();
    backendProcess = spawn(
      runtimePath,
      [path.join(appRoot, 'backend', 'src', 'server.js')],
      {
        cwd: appRoot,
        env: applicationEnvironment(settings),
        windowsHide: true,
        stdio: ['ignore', 'pipe', 'pipe']
      }
    );
    appendChildLog(backendProcess, 'backend.log');
    backendProcess.once('error', (error) => {
      log(`No se pudo iniciar el backend: ${error.message}`);
      if (!shuttingDown) {
        void shutdown().catch((cleanupError) => {
          log(`Error durante el cierre: ${cleanupError.message}`);
        });
      }
    });
    backendProcess.once('close', (code) => {
      if (!shuttingDown) {
        const message = `El backend se cerró inesperadamente (código ${code}).`;
        log(message);
        notifyError(`${message} Revisa los registros en ${logRoot}.`);
        void shutdown().catch((error) => {
          log(`Error durante el cierre: ${error.message}`);
        });
      }
    });
    await waitForApi(30000);
    staticServer = startStaticServer();
    await new Promise((resolve, reject) => {
      staticServer.once('listening', resolve);
      staticServer.once('error', reject);
    });
    isReady = true;
    log(`EduChain está disponible en http://127.0.0.1:${ports.web}.`);
    if (options.openBrowser !== false || pendingOpen) openBrowser();
    return shutdown;
  } catch (error) {
    try {
      await shutdown();
    } catch (cleanupError) {
      log(`Error limpiando luego del fallo: ${cleanupError.message}`);
    }
    throw error;
  }
}

async function setup() {
  await initializeAndSeed();
  console.log('EduChain quedó configurado con datos de demostración.');
  console.log(`Los datos se conservarán en: ${dataRoot}`);
  console.log(`Registros: ${logRoot}`);
}

async function checkResponse(response, description) {
  if (!response.ok) {
    throw new Error(`${description} respondió con HTTP ${response.status}.`);
  }
  return response;
}

async function verifyPortConflictHandling() {
  const blocker = net.createServer();
  await new Promise((resolve, reject) => {
    blocker.once('error', reject);
    blocker.listen(ports.api, '127.0.0.1', resolve);
  });
  try {
    await assertPortsAvailable([['API', ports.api]]);
    throw new Error('La comprobación no detectó un puerto API ocupado.');
  } catch (error) {
    if (!error.message.includes(`${ports.api} (API)`)) throw error;
  } finally {
    await new Promise((resolve) => blocker.close(resolve));
  }
}

async function integrationTest() {
  await assertPortsAvailable([
    ['PostgreSQL', ports.postgres],
    ['API', ports.api],
    ['Flutter Web', ports.web]
  ]);
  await verifyPortConflictHandling();
  await setup();
  await startServices({ control: false, openBrowser: false });
  try {
    const webResponse = await checkResponse(
      await fetch(`http://127.0.0.1:${ports.web}`),
      'Flutter Web'
    );
    const webHtml = await webResponse.text();
    if (!webHtml.includes('flutter_bootstrap.js')) {
      throw new Error('Flutter Web no entregó el index.html compilado.');
    }
    await checkResponse(
      await fetch(`http://127.0.0.1:${ports.api}/health`),
      'Health API'
    );
    const loginResponse = await checkResponse(
      await fetch(`http://127.0.0.1:${ports.api}/api/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'estudiante@educhain.test',
          password: 'Estudiante123!'
        })
      }),
      'Inicio de sesión de demostración'
    );
    const loginBody = await loginResponse.json();
    if (loginBody.success !== true || !loginBody.data) {
      throw new Error('La cuenta de demostración no pudo iniciar sesión.');
    }
    const offersResponse = await checkResponse(
      await fetch(`http://127.0.0.1:${ports.api}/api/ofertas`),
      'Catálogo de demostración'
    );
    const offersBody = await offersResponse.json();
    if (!offersBody.success || !Array.isArray(offersBody.data) || offersBody.data.length === 0) {
      throw new Error('El seeder no dejó ofertas de cursos para probar.');
    }
    console.log(
      'Prueba completa: conflicto de puertos, base, seeder, API, Flutter Web, ' +
      'cuenta de demostración y catálogo OK.'
    );
  } finally {
    await shutdown();
  }
}

async function stop() {
  if (await sendControl('stop')) {
    const deadline = Date.now() + 30000;
    while (Date.now() < deadline) {
      if (!(await sendControl('status'))) {
        if (postgresIsRunning()) {
          throw new Error(`PostgreSQL sigue activo. Revisa los registros en ${logRoot}.`);
        }
        return;
      }
      await new Promise((resolve) => setTimeout(resolve, 250));
    }
    throw new Error(`EduChain no se detuvo a tiempo. Revisa los registros en ${logRoot}.`);
  }
  if (postgresIsRunning()) {
    await stopPostgres();
    console.log('Se detuvo la instancia local de PostgreSQL.');
  } else {
    console.log('EduChain ya estaba detenido.');
  }
}

async function main() {
  const command = process.argv[2] || 'start';
  if (command === 'setup') {
    await setup();
  } else if (command === 'start') {
    if (await sendControl('open')) return;
    try {
      await startServices({ control: true, openBrowser: true });
    } catch (error) {
      if (await sendControl('open')) return;
      log(error.stack || error.message);
      notifyError(`${error.message}\n\nRegistros: ${logRoot}`);
      throw error;
    }
  } else if (command === 'stop') {
    await stop();
  } else if (command === 'test') {
    await integrationTest();
  } else {
    throw new Error('Uso: launcher.js <setup|start|stop|test>.');
  }
}

if (require.main === module) {
  main().catch((error) => {
    log(error.stack || error.message);
    console.error(error.message);
    process.exitCode = 1;
  });
}
