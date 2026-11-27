<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\Reportes\ClientesController;
use App\Http\Controllers\Api\Reportes\CobranzasController;
use App\Http\Controllers\Api\Reportes\CursosController;
use App\Http\Controllers\Api\Reportes\FiltrosController;
use App\Http\Controllers\Api\Reportes\ResumenController;
use App\Http\Controllers\Api\Reportes\VendedoresController;
use App\Http\Controllers\Api\Reportes\VentasController;
use Illuminate\Support\Facades\Route;

// Máximo 5 intentos de login por minuto por IP + usuario
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:login');

Route::middleware(['auth:sanctum', 'throttle:api'])->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::prefix('reportes')->group(function () {
        Route::get('filtros/base', [FiltrosController::class, 'base']);
        Route::get('filtros/eventos', [FiltrosController::class, 'eventos']);

        // Módulo: Resumen
        Route::get('resumen/kpis', [ResumenController::class, 'kpis']);

        // Módulo: Ventas
        Route::get('ventas/tendencia', [VentasController::class, 'tendencia']);
        Route::get('ventas/metodos', [VentasController::class, 'metodos']);
        Route::get('ventas/origenes', [VentasController::class, 'origenes']);
        Route::get('ventas/medios', [VentasController::class, 'medios']);
        Route::get('ventas/tipos', [VentasController::class, 'tipos']);
        Route::get('ventas/estados', [VentasController::class, 'estados']);

        // Módulo: Vendedores
        Route::get('vendedores/ranking', [VendedoresController::class, 'ranking']);
        Route::get('vendedores/evolucion', [VendedoresController::class, 'evolucion']);
        Route::get('vendedores/anulaciones', [VendedoresController::class, 'anulaciones']);

        // Módulo: Cursos
        Route::get('cursos/top', [CursosController::class, 'top']);
        Route::get('cursos/categorias', [CursosController::class, 'categorias']);
        Route::get('cursos/ocupacion', [CursosController::class, 'ocupacion']);
        Route::get('cursos/sedes', [CursosController::class, 'sedes']);
        Route::get('cursos/turnos', [CursosController::class, 'turnos']);
        Route::get('cursos/estados', [CursosController::class, 'estados']);

        // Módulo: Clientes
        Route::get('clientes/distritos', [ClientesController::class, 'distritos']);
        Route::get('clientes/evolucion', [ClientesController::class, 'evolucion']);
        Route::get('clientes/fidelizacion', [ClientesController::class, 'fidelizacion']);
        Route::get('clientes/top', [ClientesController::class, 'top']);
        Route::get('clientes/documentos', [ClientesController::class, 'documentos']);

        // Módulo: Cobranzas
        Route::get('cobranzas/kpis', [CobranzasController::class, 'kpis']);
        Route::get('cobranzas/antiguedad', [CobranzasController::class, 'antiguedad']);
        Route::get('cobranzas/deudores', [CobranzasController::class, 'deudores']);
        Route::get('cobranzas/cuotas', [CobranzasController::class, 'cuotas']);
    });
});
