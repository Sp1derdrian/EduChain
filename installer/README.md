# Instalador de EduChain para Windows

El paquete es un instalador offline para Windows x64. Instala por usuario en
`%LOCALAPPDATA%\Programs\EduChain`, conserva PostgreSQL y su configuración en
`%LOCALAPPDATA%\EduChain`, y no instala un servicio de Windows.

El proyecto sigue usando dos servicios y puertos separados:

- PostgreSQL local: `5432`
- API Node: `3000`
- Interfaz Flutter Web: `8080`

El setup avisa que deben estar libres y el bootstrap comprueba los puertos.
No se conecta a una base PostgreSQL preexistente. En la instalación se inicializa
una instancia propia, se crea la base `educhain_db` y se ejecuta una vez el seeder.
La casilla informativa aparece marcada y deshabilitada; la preparación no se puede
omitir desde el instalador.

Los accesos directos **EduChain** y **Detener EduChain** inician y detienen el
backend y la instancia local. La desinstalación conserva los datos y, al
finalizar, muestra la ubicación para borrarlos manualmente.

## Construcción local

Requisitos de construcción: Node.js 26.14.0, Flutter 3.50.2, Inno Setup 6 y
PowerShell. Desde la raíz del repositorio:

```powershell
npm.cmd --prefix backend ci --omit=dev
Set-Location .\mobile
flutter pub get
flutter build web --release --dart-define=API_BASE_URL=http://127.0.0.1:3000/api
Set-Location ..
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\installer\prepare-bundle.ps1
& "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" .\installer\EduChain.iss
```

El instalador final se crea en `installer\dist`. La preparación descarga Node.js y
los binarios Windows de PostgreSQL desde sus proveedores y verifica sus hashes.

## GitHub Actions

El workflow `Build Windows installer` se puede ejecutar manualmente o con una
etiqueta `installer-v*`. Produce un artefacto de Actions; no crea ni publica un
GitHub Release automáticamente. El workflow construye el paquete y ejecuta una
prueba de integración de la base, el seeder, la API, Flutter Web y la cuenta de
demostración.

## Límites conocidos

- El backend permanece sin cambios y sigue escuchando en el puerto `3000` con el
  comportamiento de red actual. En equipos que permitan conexiones entrantes,
  Windows Firewall puede afectar su exposición en la red local.
- Las funciones que cargan contenido remoto, como videos de YouTube y traducción
  en línea, requieren internet. La instalación y los servicios locales no.
- Los archivos de entregas de esta demo se guardan bajo la carpeta de la
  aplicación; la base de PostgreSQL y sus datos de demostración sí se conservan
  al desinstalar.
- No se incluye firma de código, por lo que SmartScreen puede mostrar una
  advertencia al abrir el instalador.
