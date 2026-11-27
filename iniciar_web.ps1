# ============================================================================
#  Publica la VERSIÓN WEB del Dashboard EDP para abrirla desde otro equipo
#  (por ejemplo, la PC del salón conectada al proyector).
#
#  Uso (PowerShell, desde la carpeta del proyecto):
#     powershell -ExecutionPolicy Bypass -File .\iniciar_web.ps1
#     powershell -ExecutionPolicy Bypass -File .\iniciar_web.ps1 -Compilar   # recompila la app web
#     powershell -ExecutionPolicy Bypass -File .\iniciar_web.ps1 -Ngrok      # además, enlace público por internet
#
#  Luego, en el otro equipo, abre en el navegador la dirección que se muestra:
#     http://IP-DE-ESTA-LAPTOP:8000/app/
# ============================================================================
param(
    [switch]$Compilar,
    [switch]$Ngrok
)

$ErrorActionPreference = 'Stop'
$raiz = $PSScriptRoot
$puerto = 8000
$backend = Join-Path $raiz 'backend_api_php'
$destinoWeb = Join-Path $backend 'public\app'

function Write-Paso($texto) { Write-Host "`n>> $texto" -ForegroundColor Cyan }

# --- 1. MySQL ---------------------------------------------------------------
Write-Paso 'Verificando MySQL en 127.0.0.1:3306...'
$mysql = Test-NetConnection -ComputerName 127.0.0.1 -Port 3306 -WarningAction SilentlyContinue
if (-not $mysql.TcpTestSucceeded) {
    Write-Host 'MySQL no está encendido. Abre Laragon y presiona "Iniciar todo".' -ForegroundColor Red
    exit 1
}
Write-Host 'MySQL OK' -ForegroundColor Green

# --- 2. Compilar la app web (solo si hace falta) -----------------------------
if ($Compilar -or -not (Test-Path (Join-Path $destinoWeb 'index.html'))) {
    Write-Paso 'Compilando la versión web de la app (tarda 1-2 minutos)...'
    Push-Location (Join-Path $raiz 'app_dashboard_as')
    try {
        flutter build web --release --base-href /app/ --no-web-resources-cdn
        if ($LASTEXITCODE -ne 0) { throw 'Falló la compilación web de Flutter.' }
    } finally { Pop-Location }

    if (Test-Path $destinoWeb) { Remove-Item -Recurse -Force $destinoWeb }
    Copy-Item -Recurse (Join-Path $raiz 'app_dashboard_as\build\web') $destinoWeb
    Write-Host 'App web copiada a backend_api_php\public\app' -ForegroundColor Green
}

# --- 3. Direcciones para abrir desde otro equipo -----------------------------
$ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object {
        $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' -and
        $_.InterfaceAlias -notmatch 'Loopback|vEthernet|VirtualBox|VMware|WSL'
    } |
    Select-Object -ExpandProperty IPAddress

Write-Paso 'Abre una de estas direcciones en el navegador del otro equipo (misma red Wi-Fi):'
foreach ($ip in $ips) { Write-Host "    http://${ip}:$puerto/app/" -ForegroundColor Green }
Write-Host "    (en esta laptop: http://127.0.0.1:$puerto/app/)" -ForegroundColor DarkGray
Write-Host ''
Write-Host 'Si Windows pregunta por el Firewall para PHP, elige "Permitir acceso".' -ForegroundColor Yellow
Write-Host 'Si el otro equipo no carga la página, la red bloquea conexiones entre equipos:' -ForegroundColor Yellow
Write-Host '  conecta ambos al hotspot de tu celular, o usa la opción -Ngrok.' -ForegroundColor Yellow

# --- 4. Enlace público con ngrok (opcional) ----------------------------------
if ($Ngrok) {
    $ngrokExe = 'C:\laragon\bin\ngrok\ngrok.exe'
    if (-not (Test-Path $ngrokExe)) {
        $cmd = Get-Command ngrok -ErrorAction SilentlyContinue
        if ($cmd) { $ngrokExe = $cmd.Source } else { throw 'No se encontró ngrok.' }
    }
    Write-Paso 'Abriendo ngrok en otra ventana...'
    Write-Host 'Busca la línea "Forwarding https://xxxx.ngrok-free.app" y abre esa URL + /app/' -ForegroundColor Yellow
    Write-Host '(La primera vez necesitas: ngrok config add-authtoken TU_TOKEN  -> cuenta gratis en ngrok.com)' -ForegroundColor DarkGray
    Start-Process -FilePath $ngrokExe -ArgumentList 'http', "$puerto"
}

# --- 5. Servidor Laravel accesible en la red ---------------------------------
Write-Paso "Iniciando el servidor en el puerto $puerto (Ctrl + C para detener)..."
$php = Get-ChildItem 'C:\laragon\bin\php' -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notmatch 'nts' } |
    Sort-Object Name -Descending |
    ForEach-Object { Join-Path $_.FullName 'php.exe' } |
    Select-Object -First 1
if (-not $php) { $php = 'php' }

Set-Location $backend
& $php artisan serve --host=0.0.0.0 --port=$puerto
