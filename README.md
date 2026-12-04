# Guía de inicialización de EduChain

Pasos para clonar el proyecto, iniciar PostgreSQL con Docker y ejecutar el backend y Flutter Web en Windows usando PowerShell.

## 1. Requisitos

Instala y verifica que estén disponibles en tu equipo (puedes descargarlos desde sus sitios oficiales si aún no los tienes):

- **Git:** [Descargar Git](https://git-scm.com/downloads)
- **Docker Desktop** con Docker Compose v2 (ábrelo antes de continuar): [Descargar Docker Desktop](https://www.docker.com/products/docker-desktop/)
- **Node.js 18 o posterior** y npm: [Descargar Node.js](https://nodejs.org/)
- **Flutter 3.50 o posterior** (incluye Dart 3.14 o posterior): [Descargar Flutter SDK](https://docs.flutter.dev/get-started/install)
- **Un navegador compatible**, como [Google Chrome](https://www.google.com/chrome/) o [Microsoft Edge](https://www.microsoft.com/edge).

Puedes comprobar las herramientas desde PowerShell:

```powershell
git --version
docker --version
docker compose version
node --version
npm --version
flutter --version
```

## 2. Clonar el repositorio

Reemplaza la URL de ejemplo por la URL real del repositorio:

```powershell
git clone https://github.com/ORGANIZACION/REPOSITORIO.git EduChain
Set-Location .\EduChain
```

En adelante, los comandos de Docker se ejecutan desde la raíz de `EduChain`.

## 3. Configuración local

El proyecto incluye valores de desarrollo en `.env.example`. El backend los carga como configuración de respaldo y Docker Compose los usa para PostgreSQL. Para arrancar con los valores predeterminados no es necesario crear `.env`.

Si necesitas personalizar la configuración, crea `.env` solo si aún no existe y modifica sus valores:

```powershell
if (-not (Test-Path .env)) {
    Copy-Item .env.example .env
}
```

No sobrescribas un `.env` existente ni compartas sus secretos. Para esta configuración local, `DB_HOST` debe ser `localhost` y `DB_PORT` normalmente `5432`, porque la API se ejecuta fuera de Docker.

## 4. Iniciar PostgreSQL con Docker

Desde la raíz del proyecto:

```powershell
docker compose up -d --wait postgres
```

Este Compose levanta **solo PostgreSQL** dentro del contenedor `educhain-postgres`. Al crear el volumen por primera vez, PostgreSQL ejecuta `database/init.sql` automáticamente. Los datos se conservan en el volumen `educhain_postgres_data`.

Comprueba que el contenedor esté listo:

```powershell
docker compose ps
```

Debe aparecer el servicio `postgres` como activo. Para ver su registro:

```powershell
docker compose logs -f postgres
```

Pulsa `Ctrl+C` para dejar de seguir los logs; esto no detiene el contenedor.

## 5. Instalar dependencias y arrancar el backend

Abre una **segunda terminal de PowerShell** en la raíz del proyecto y ejecuta:

```powershell
Set-Location .\backend
npm install
npm run setup
npm run dev
```

`npm run setup` prepara los datos de demostración y es idempotente. El backend también ejecuta el seeder al iniciar en configuración de desarrollo, por lo que `npm run setup` puede omitirse después de la primera inicialización. `npm run dev` inicia la API con recarga durante el desarrollo.

La API debe quedar disponible en `http://localhost:3000`. Verifica que responde abriendo:

```text
http://localhost:3000/health
```

La respuesta correcta incluye `"status":"ok"`.

## 6. Instalar dependencias y arrancar Flutter Web

Abre una **tercera terminal de PowerShell** en la raíz del proyecto:

```powershell
Set-Location .\mobile
flutter pub get
flutter run -d web-server --web-port 8080
```

Cuando Flutter muestre la dirección del servidor, abre `http://localhost:8080` en Edge o Chrome. La configuración de la app detecta Flutter Web y usa por defecto la API en `http://localhost:3000/api`.

Deja abiertas las terminales del backend y Flutter mientras usas la aplicación.

## 7. Cuentas de demostración

Después de cargar los datos de demostración, puedes iniciar sesión con:

- Estudiante: `estudiante@educhain.test` / `Estudiante123!`
- Instructor: `instructor@educhain.test` / `Instructor123!`

Son credenciales de evaluación local; no deben utilizarse en producción.

## 8. Detener los servicios

En las terminales de Flutter y backend, pulsa `Ctrl+C`. Después, desde la raíz del proyecto, puedes detener y retirar el contenedor:

```powershell
docker compose down
```

El volumen de PostgreSQL se conserva. **No uses `docker compose down -v` salvo que quieras borrar también los datos de la base de datos.**

Para volver a iniciar PostgreSQL más adelante:

```powershell
docker compose up -d --wait postgres
```

Luego inicia nuevamente el backend y Flutter siguiendo los pasos 5 y 6.

## Perfil de usuario

- El registro y la pantalla de perfil permiten guardar datos personales opcionales y datos académicos según el tipo de perfil. Se almacenan en las columnas existentes de `USUARIO`, `ESTUDIANTE` e `INSTRUCTOR`; no requieren cambios en `database/init.sql`.
- `PATCH /api/auth/me` actualiza el perfil autenticado, incluido el país y el idioma preferido. El correo electrónico no se puede cambiar desde esta pantalla.

## Solución de problemas

- **Docker no inicia o PostgreSQL no aparece listo:** confirma que Docker Desktop está ejecutándose y revisa `docker compose logs postgres`.
- **Error de conexión en el backend:** espera a que `docker compose ps` muestre PostgreSQL activo y confirma `DB_HOST=localhost` y `DB_PORT=5432` en la configuración local.
- **El puerto 5432 ya está ocupado:** configura otro `DB_PORT` en `.env` y vuelve a iniciar el contenedor y el backend usando ese mismo puerto.
- **No aparecen cursos o cuentas de prueba:** desde `backend`, ejecuta `npm run setup` y revisa el resultado antes de reiniciar `npm run dev`.
- **El puerto 8080 está ocupado:** detén el proceso que lo usa o cambia `--web-port 8080` por otro puerto disponible y abre esa dirección en el navegador.
- **Cambiaste el puerto o la dirección de la API:** inicia Flutter con `--dart-define=API_BASE_URL=http://localhost:3000/api`, sustituyendo host y puerto si corresponde.

