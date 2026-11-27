# ============================================================================
#  Inicia el entorno del Dashboard EDP con el teléfono conectado por USB.
#
#  Uso (desde la carpeta del proyecto, en PowerShell):
#     powershell -ExecutionPolicy Bypass -File .\iniciar_entorno.ps1
#
#  Qué hace:
#    1. Verifica que MySQL (Laragon) esté encendido.
#    2. Detecta el teléfono por USB y ejecuta "adb reverse tcp:8000 tcp:8000",
#       para que la app acceda a 127.0.0.1:8000 de la PC a través del cable.
#    3. Levanta la API Laravel en http://127.0.0.1:8000
#  Luego, en otra terminal:  cd app_dashboard_as ; flutter run
# ============================================================================

$ErrorActionPreference = 'Stop'
$raiz = $PSScriptRoot
$puerto = 8000

function Write-Paso($texto) { Write-Host "`n>> $texto" -ForegroundColor Cyan }

# --- 1. MySQL ---------------------------------------------------------------
Write-Paso 'Verificando MySQL en 127.0.0.1:3306...'
$mysql = Test-NetConnection -ComputerName 127.0.0.1 -Port 3306 -WarningAction SilentlyContinue
if (-not $mysql.TcpTestSucceeded) {
    Write-Host 'MySQL no está encendido. Abre Laragon y presiona "Iniciar todo".' -ForegroundColor Red
    exit 1
}
Write-Host 'MySQL OK' -ForegroundColor Green

# --- 2. Teléfono por USB ----------------------------------------------------
Write-Paso 'Buscando el teléfono conectado por USB...'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
if (-not (Test-Path $adb)) {
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { $adb = $cmd.Source } else { throw 'No se encontró adb. Instala Android SDK Platform-Tools.' }
}

$dispositivos = & $adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' }
if (-not $dispositivos) {
    Write-Host 'No hay teléfono autorizado. Conecta el cable, activa "Depuración USB" y acepta el aviso en el teléfono.' -ForegroundColor Yellow
} else {
    & $adb reverse "tcp:$puerto" "tcp:$puerto" | Out-Null
    Write-Host "Teléfono listo: $($dispositivos -join ', ')  (adb reverse tcp:$puerto activo)" -ForegroundColor Green
}

# --- 3. API Laravel ---------------------------------------------------------
Write-Paso "Iniciando la API Laravel en http://127.0.0.1:$puerto ..."
# Se prefiere el PHP de Laragon que incluye la extensión mbstring
$php = Get-ChildItem 'C:\laragon\bin\php' -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notmatch 'nts' } |
    Sort-Object Name -Descending |
    ForEach-Object { Join-Path $_.FullName 'php.exe' } |
    Select-Object -First 1
if (-not $php) { $php = 'php' }

Write-Host 'Deja esta ventana abierta. Para detener el servidor presiona Ctrl + C.' -ForegroundColor Yellow
Write-Host 'En otra terminal ejecuta:  cd app_dashboard_as ; flutter run' -ForegroundColor Yellow
Set-Location (Join-Path $raiz 'backend_api_php')
& $php artisan serve --host=127.0.0.1 --port=$puerto
