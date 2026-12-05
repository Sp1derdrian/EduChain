$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
$buildRoot = Join-Path $PSScriptRoot '.build'
$stageRoot = Join-Path $buildRoot 'stage'
$downloadsRoot = Join-Path $buildRoot 'downloads'
$extractRoot = Join-Path $buildRoot 'extract'

$nodeVersion = '26.14.0'
$nodeArchiveName = "node-v$nodeVersion-win-x64.zip"
$nodeArchiveUrl = "https://nodejs.org/dist/v$nodeVersion/$nodeArchiveName"
$nodeArchiveHash = '3a86e25cddbf8d669289f91130c59ba6b0d4a0f4726a5a1d85f26ea50806920c'
$postgresArchiveName = 'postgresql-16.16-3-windows-x64-binaries.zip'
$postgresArchiveUrl = "https://get.enterprisedb.com/postgresql/$postgresArchiveName"
$postgresArchiveHash = 'aef2668e9caf7cb7106335b57b098cb400afe9796912a28f9404de0f5d075ac1'

function Get-VerifiedArchive {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$ExpectedHash
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        Invoke-WebRequest -Uri $Url -OutFile $Path -UseBasicParsing
    }
    $actualHash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne $ExpectedHash) {
        throw "Hash SHA-256 incorrecto para $([IO.Path]::GetFileName($Path))."
    }
}

if (Test-Path -LiteralPath $stageRoot) {
    Remove-Item -LiteralPath $stageRoot -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $stageRoot, $downloadsRoot, $extractRoot | Out-Null

$nodeArchive = Join-Path $downloadsRoot $nodeArchiveName
$postgresArchive = Join-Path $downloadsRoot $postgresArchiveName
Get-VerifiedArchive -Url $nodeArchiveUrl -Path $nodeArchive -ExpectedHash $nodeArchiveHash
Get-VerifiedArchive -Url $postgresArchiveUrl -Path $postgresArchive -ExpectedHash $postgresArchiveHash

$nodeExtract = Join-Path $extractRoot 'node'
$postgresExtract = Join-Path $extractRoot 'postgresql'
$nodeRoot = Join-Path $nodeExtract "node-v$nodeVersion-win-x64"
$postgresRoot = Join-Path $postgresExtract 'pgsql'
if (-not (Test-Path -LiteralPath (Join-Path $nodeRoot 'node.exe'))) {
    New-Item -ItemType Directory -Force -Path $nodeExtract | Out-Null
    Expand-Archive -LiteralPath $nodeArchive -DestinationPath $nodeExtract -Force
    Write-Host 'Node.js archive extracted.'
}
$postgresRuntimeComplete = (
   (Test-Path -LiteralPath (Join-Path $postgresRoot 'bin\initdb.exe')) -and
   (Test-Path -LiteralPath (Join-Path $postgresRoot 'share\timezonesets\Africa.txt')) -and
   (Test-Path -LiteralPath (Join-Path $postgresRoot 'share\timezonesets\Europe.txt'))
)
if (-not $postgresRuntimeComplete) {
   if (Test-Path -LiteralPath $postgresExtract) {
       Remove-Item -LiteralPath $postgresExtract -Recurse -Force
   }
    New-Item -ItemType Directory -Force -Path $postgresExtract | Out-Null
    Expand-Archive -LiteralPath $postgresArchive -DestinationPath $postgresExtract -Force
    Write-Host 'PostgreSQL archive extracted.'
}
$postgresRuntimeComplete = (
   (Test-Path -LiteralPath (Join-Path $postgresRoot 'bin\initdb.exe')) -and
   (Test-Path -LiteralPath (Join-Path $postgresRoot 'share\timezonesets\Africa.txt')) -and
   (Test-Path -LiteralPath (Join-Path $postgresRoot 'share\timezonesets\Europe.txt'))
)
if (-not $postgresRuntimeComplete) {
    $initdb = Get-ChildItem -LiteralPath $postgresExtract -Filter initdb.exe -Recurse |
        Select-Object -First 1
   if (-not $initdb -or -not $postgresRuntimeComplete) {
       throw 'El archivo de PostgreSQL no se extrajo completamente.'
    }
    $postgresRoot = Split-Path -Parent (Split-Path -Parent $initdb.FullName)
}

$runtimeStage = Join-Path $stageRoot 'runtime'
$postgresStage = Join-Path $stageRoot 'postgresql'
$backendStage = Join-Path $stageRoot 'backend'
$mobileStage = Join-Path $stageRoot 'mobile\web'
$databaseStage = Join-Path $stageRoot 'database'
$toolsStage = Join-Path $stageRoot 'tools'
New-Item -ItemType Directory -Force -Path `
    $runtimeStage, $postgresStage, $backendStage, $mobileStage, $databaseStage, $toolsStage |
    Out-Null

Write-Host 'Copying Node.js runtime and licenses...'
Copy-Item -LiteralPath (Join-Path $nodeRoot 'node.exe') -Destination $runtimeStage
Get-ChildItem -LiteralPath $nodeRoot -Filter '*.dll' -File |
    Copy-Item -Destination $runtimeStage
Get-ChildItem -LiteralPath $nodeRoot -Filter 'LICENSE*' -File |
    Copy-Item -Destination $runtimeStage

Write-Host 'Copying PostgreSQL runtime files...'
foreach ($directory in @('bin', 'lib', 'share')) {
    Copy-Item -LiteralPath (Join-Path $postgresRoot $directory) `
        -Destination $postgresStage -Recurse -Force
}
Get-ChildItem -LiteralPath $postgresRoot -Filter '*license*.txt' -File |
    Copy-Item -Destination $postgresStage
Get-ChildItem -LiteralPath $postgresRoot -Filter 'server_license.txt' -File |
    Copy-Item -Destination $postgresStage

Write-Host 'Copying backend and Flutter Web...'

$backendRoot = Join-Path $repositoryRoot 'backend'
Copy-Item -LiteralPath (Join-Path $backendRoot 'src') -Destination $backendStage -Recurse
Copy-Item -LiteralPath (Join-Path $backendRoot 'package.json') -Destination $backendStage
Copy-Item -LiteralPath (Join-Path $backendRoot 'package-lock.json') -Destination $backendStage
Copy-Item -LiteralPath (Join-Path $backendRoot 'node_modules') -Destination $backendStage -Recurse

$webBuild = Join-Path $repositoryRoot 'mobile\build\web'
if (-not (Test-Path -LiteralPath (Join-Path $webBuild 'index.html'))) {
    throw 'No se encontró mobile\build\web. Compila Flutter Web antes de preparar el paquete.'
}
Copy-Item -Path (Join-Path $webBuild '*') -Destination $mobileStage -Recurse -Force
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'database\init.sql') -Destination $databaseStage
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'launcher.js') -Destination $toolsStage
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'start.vbs') -Destination $toolsStage
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'stop.vbs') -Destination $toolsStage
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'LEEME.txt') -Destination $stageRoot

$requiredFiles = @(
    (Join-Path $runtimeStage 'node.exe'),
    (Join-Path $postgresStage 'bin\initdb.exe'),
    (Join-Path $postgresStage 'bin\pg_ctl.exe'),
    (Join-Path $postgresStage 'bin\psql.exe'),
    (Join-Path $postgresStage 'bin\createdb.exe'),
    (Join-Path $backendStage 'src\server.js'),
    (Join-Path $databaseStage 'init.sql'),
    (Join-Path $mobileStage 'index.html'),
    (Join-Path $toolsStage 'launcher.js')
)
foreach ($requiredFile in $requiredFiles) {
    if (-not (Test-Path -LiteralPath $requiredFile)) {
        throw "Falta un archivo requerido para el instalador: $requiredFile"
    }
}

Write-Host "Bundle preparado en: $stageRoot"
