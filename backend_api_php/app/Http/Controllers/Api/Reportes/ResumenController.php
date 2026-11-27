<?php

namespace App\Http\Controllers\Api\Reportes;

use App\Support\ReportFilters;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ResumenController extends ReporteController
{
    /** Indicadores clave (KPI) del negocio. */
    public function kpis(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        // Ingresos efectivamente cobrados
        $pagos = $f->applyToPagos(DB::table('pagos')->where('pagos.estado', 'PAGADO'));
        $ingresos = (float) (clone $pagos)->sum('pagos.monto');
        $operaciones = (clone $pagos)->count();

        // Ventas (matrículas) no anuladas
        $ventas = $f->applyToVentas(DB::table('ventas')->where('ventas.estado', '<>', 'ANULADO'));
        $nroVentas = (clone $ventas)->count();
        $montoVendido = (float) (clone $ventas)->sum('ventas.total');
        $saldoPendiente = (float) (clone $ventas)->sum('ventas.saldo_pendiente');

        // Alumnos inscritos (cantidad en detalle de ventas no anuladas)
        $inscritos = (int) $f->applyToEventos(
            DB::table('detalle_ventas')
                ->join('ventas', 'detalle_ventas.venta_id', '=', 'ventas.id')
                ->join('eventos', 'detalle_ventas.evento_id', '=', 'eventos.id')
                ->join('cursos', 'eventos.curso_id', '=', 'cursos.id')
                ->where('ventas.estado', '<>', 'ANULADO')
        )->sum('detalle_ventas.cantidad');

        // Alumnos nuevos (clientes registrados en el periodo)
        $nuevosAlumnos = $f->applyToClientes(DB::table('clientes'))->count();

        // Eventos abiertos y ocupación
        $eventos = $f->applyToEventos(
            DB::table('eventos')->join('cursos', 'eventos.curso_id', '=', 'cursos.id')
        );
        $eventosAbiertos = (clone $eventos)->where('eventos.estado', 'ABIERTO')->count();
        $aforo = (clone $eventos)->where('eventos.stock_maximo', '>', 0)
            ->selectRaw('SUM(eventos.stock_vendido) as vendidos, SUM(eventos.stock_maximo) as maximo')
            ->first();
        $ocupacion = ($aforo && $aforo->maximo > 0) ? round($aforo->vendidos * 100 / $aforo->maximo, 1) : 0.0;

        return response()->json([
            'contexto' => $f->periodo()->nombre ?? 'Total histórico',
            'ingresos' => round($ingresos, 2),
            'operaciones_pago' => $operaciones,
            'nro_ventas' => $nroVentas,
            'monto_vendido' => round($montoVendido, 2),
            'ticket_promedio' => $nroVentas > 0 ? round($montoVendido / $nroVentas, 2) : 0.0,
            'saldo_pendiente' => round($saldoPendiente, 2),
            'alumnos_inscritos' => $inscritos,
            'alumnos_nuevos' => $nuevosAlumnos,
            'eventos_abiertos' => $eventosAbiertos,
            'ocupacion_promedio' => $ocupacion,
        ]);
    }
}
