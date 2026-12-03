# EduChain

Monorepo de demostración con PostgreSQL, API REST en Express/Sequelize y app Flutter.

## Requisitos

- Docker Desktop con Docker Compose, Node.js 18 o posterior, Flutter 3.50 o posterior y Dart 3.14 o posterior.
- Para Android, inicia un emulador Android antes de ejecutar `flutter run`.

## Arranque local con Docker

Desde la raíz del proyecto, inicia PostgreSQL. Compose importa automáticamente `database/init.sql` y espera a que el servicio esté listo:

```powershell
docker compose up -d --wait postgres
```

Inicia la API desde otra terminal:

```powershell
Set-Location backend
npm install
npm run setup
npm start
```

`npm run setup` comprueba la conexión y carga los datos de demostración. Si la base de datos está vacía, aplica el esquema directamente desde `database/init.sql`; no genera un esquema alternativo con Sequelize. También migra el sello de tiempo de certificados existente a una columna con zona horaria, conservando el UTC usado por los certificados emitidos. El servidor vuelve a ejecutar el seeder al arrancar porque `AUTO_SEED_ON_STARTUP=true` en `.env.example`; la operación es idempotente.

La API queda disponible en `http://localhost:3000`. Cuentas de evaluación:

- Estudiante: `estudiante@educhain.test` / `Estudiante123!`
- Instructor: `instructor@educhain.test` / `Instructor123!`

## Arranque de Flutter

Si `mobile` todavía no tiene directorios de plataforma, genéralos una vez:

```powershell
Set-Location mobile
flutter create --platforms=android,ios,web,windows .
flutter pub get
flutter run
```

`API_BASE_URL` se detecta automáticamente: Android Emulator usa `http://10.0.2.2:3000/api`; Web, Windows e iOS usan `http://localhost:3000/api`. Para un dispositivo físico, configura una URL accesible desde ese dispositivo:

```powershell
flutter run --dart-define=API_BASE_URL=http://<IP-DE-TU-COMPUTADORA>:3000/api
```

Para desarrollo Android con HTTP local, agrega `android:usesCleartextTraffic="true"` al elemento `<application>` de `android/app/src/main/AndroidManifest.xml`. En despliegues reales, usa HTTPS y secretos propios.

## Ejecución con PostgreSQL local

Si ya tienes PostgreSQL 16, crea la base `educhain_db`, ejecuta `database/init.sql` y configura `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` y `DB_PASSWORD` en un `.env` en la raíz. Después ejecuta los pasos de instalación y arranque del backend anteriores.

## Notas

- `mobile/lib/core/api_config.dart` permite sobreescribir la URL con `--dart-define=API_BASE_URL=...`.
- Las pasarelas de pago y la blockchain son simulaciones locales para evaluación.

## Cursos, entregas y certificados

- `GET /api/cursos`, `GET /api/ofertas` y sus detalles aceptan `?lang=es|en|fr|pt`; también respetan `Accept-Language`. Los cursos de demostración se traducen con un diccionario local. El contenido nuevo usa MyMemory sin API key, con caché en memoria y fallback al texto original si la traducción no está disponible; ese contenido se envía al servicio externo para traducirlo.
- Las entregas aceptan JSON con texto o `multipart/form-data` con un archivo en `file` o `archivo`. Se permiten archivos técnicos de hasta 10 MB; se sirven desde `/uploads` como descargas y no requieren cambios en `database/init.sql`.
- La pantalla del certificado ofrece enlaces para compartir, copia de su URL de verificación y guarda una imagen PNG para Instagram.
- Las credenciales demo solo se muestran en el log de desarrollo; no uses las claves de ejemplo en producción.

## Herramientas de instructor

- `GET /api/instructor/entregas` lista las entregas pendientes primero; `PATCH /api/instructor/entregas/:id/calificar` recibe `puntaje_obtenido` y `retroalimentacion`, y actualiza la calificación final de la inscripción. Ambas rutas requieren autenticación y perfil de instructor.
- `POST /api/cursos/completo` crea en una transacción el curso, su oferta activa, módulos, actividades, recursos YouTube opcionales y evaluación final. El cuerpo contiene `curso`, `oferta` y `modulos`; los catálogos de país, idioma e institución se consultan en `/api/catalogos/paises`, `/api/catalogos/idiomas` y `/api/catalogos/instituciones`.
- Ninguna de estas funciones modifica las 23 tablas de `database/init.sql`.
