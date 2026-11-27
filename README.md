# Dashboard EDP – App de reportería

App móvil (Flutter) de inteligencia de negocio para la Escuela EDP. Consume una
API REST en Laravel que lee la base de datos `db_edp` del sistema de ventas.

```
Teléfono (Flutter)  ──cable USB / adb reverse──►  API Laravel :8000  ──►  MySQL db_edp
```

## Módulos de reportes

Todos los módulos responden a los **filtros globales** (periodo, categoría y evento).

| Módulo | Reportes |
|---|---|
| **Resumen** | 8 KPIs (ingresos, ventas, ticket promedio, saldo por cobrar, inscritos, alumnos nuevos, eventos abiertos, ocupación), tendencia de ingresos, top 5 cursos |
| **Ventas** | Tendencia mensual, métodos de pago, origen de captación, medios de contacto, tipo de venta, estado de ventas |
| **Vendedores** | KPIs del equipo, ranking de asesores, saldo pendiente por asesor, ventas mensuales, anulaciones por asesor |
| **Cursos** | Cursos más vendidos, ingresos por categoría, tasa de ocupación, alumnos por sede y por turno, estado de eventos |
| **Clientes** | Nuevos alumnos por mes, fidelización (una compra vs. recurrentes), distritos, mejores clientes, tipo de documento |
| **Cobranzas** | KPIs de deuda, antigüedad de la deuda, principales deudores, cronograma de cuotas (vencidas resaltadas) |

## Cómo ejecutarlo (teléfono por cable USB)

1. Abre **Laragon** y presiona *Iniciar todo* (MySQL debe estar encendido).
2. Conecta el teléfono por USB con la *Depuración USB* activada.
3. En PowerShell, desde esta carpeta:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\iniciar_entorno.ps1
   ```
   El script configura `adb reverse tcp:8000 tcp:8000` y levanta la API en `127.0.0.1:8000`.
4. En otra terminal:
   ```powershell
   cd app_dashboard_as
   flutter run
   ```

> Si desconectas y vuelves a conectar el cable, ejecuta de nuevo
> `adb reverse tcp:8000 tcp:8000` (o vuelve a correr el script).

**Por Wi-Fi en lugar de cable:** levanta la API con `php artisan serve --host=0.0.0.0 --port=8000`
y ejecuta la app con `flutter run --dart-define=API_URL=http://IP_DE_TU_PC:8000/api`.

## Versión web (abrir desde otro equipo o un proyector)

La misma app se puede usar desde el navegador de cualquier equipo en la misma red Wi-Fi:

```powershell
powershell -ExecutionPolicy Bypass -File .\iniciar_web.ps1            # la primera vez compila la app web
powershell -ExecutionPolicy Bypass -File .\iniciar_web.ps1 -Compilar  # tras cambiar código Flutter
```

El script muestra la dirección a abrir, por ejemplo `http://10.36.119.46:8000/app/`.

- Si Windows pregunta por el Firewall para PHP, elige **Permitir acceso**.
- Si el otro equipo no carga la página (redes de universidad que aíslan equipos),
  conecta la laptop y el otro equipo al **hotspot de tu celular**, o usa `-Ngrok`
  para obtener un enlace público `https://...ngrok-free.app/app/`
  (requiere una cuenta gratuita y `ngrok config add-authtoken TU_TOKEN` una sola vez).

## Estructura

```
backend_api_php/
  app/Http/Controllers/Api/AuthController.php      login, me, logout
  app/Http/Controllers/Api/Reportes/*Controller.php un controlador por módulo
  app/Support/ReportFilters.php                    aplica los filtros de forma uniforme
  routes/api.php                                   /api/login y /api/reportes/...
app_dashboard_as/lib/
  config/api_config.dart     URL de la API
  core/api_service.dart      cliente HTTP, sesión y manejo de errores
  modules/modulos.dart       definición de los 6 módulos (endpoints + gráficos)
  widgets/                   KPIs, gráficos, panel de filtros, página de reporte
  screens/                   login y pantalla principal
```

**Agregar un reporte nuevo:** crea el método en el controlador del módulo, regístralo en
`routes/api.php` y añade la clave del endpoint y su tarjeta en `modules/modulos.dart`.

## Seguridad

- Login con límite de 5 intentos por minuto; los usuarios inactivos no pueden ingresar.
- Tokens Sanctum con vencimiento de 7 días (`SANCTUM_EXPIRATION`, en minutos) y revocados al cerrar sesión.
- La tabla `usuarios` es compartida con el sistema principal y guarda contraseñas en texto plano;
  el login acepta tanto texto plano como hash bcrypt. Se recomienda migrar a hash en el sistema principal.

## Pruebas

```powershell
cd backend_api_php ; C:\laragon\bin\php\php-8.3.33-Win32-vs16-x64\php.exe artisan test
cd app_dashboard_as ; flutter analyze ; flutter test
```
