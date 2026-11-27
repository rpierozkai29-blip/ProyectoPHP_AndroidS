<?php

namespace App\Http\Controllers\Api\Reportes;

use App\Support\ReportFilters;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CobranzasController extends ReporteController
{
    /** Ventas con deuda (saldo pendiente > 0) que cumplen los filtros. */
    private function ventasConDeuda(ReportFilters $f): Builder
    {
        return $f->applyToVentas(
            DB::table('ventas')
                ->whereIn('ventas.estado', ['PENDIENTE', 'PARCIAL'])
                ->where('ventas.saldo_pendiente', '>', 0)
        );
    }

    public function kpis(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);
        $hoy = now()->toDateString();

        $deuda = $this->ventasConDeuda($f)
            ->selectRaw('COUNT(*) as ventas, COALESCE(SUM(ventas.saldo_pendiente), 0) as saldo')
            ->first();

        $cuotas = $f->applyToVentas(
            DB::table('cronograma_cuotas')
                ->join('ventas', 'cronograma_cuotas.venta_id', '=', 'ventas.id')
                ->where('cronograma_cuotas.estado', '<>', 'PAGADO')
                ->where('ventas.estado', '<>', 'ANULADO')
        );
        $vencidas = (clone $cuotas)->where('cronograma_cuotas.fecha_vencimiento', '<', $hoy)
            ->selectRaw('COUNT(*) as cantidad, COALESCE(SUM(cronograma_cuotas.monto_esperado), 0) as monto')
            ->first();
        $porVencer = (clone $cuotas)
            ->whereBetween('cronograma_cuotas.fecha_vencimiento', [$hoy, now()->addDays(30)->toDateString()])
            ->selectRaw('COUNT(*) as cantidad, COALESCE(SUM(cronograma_cuotas.monto_esperado), 0) as monto')
            ->first();

        $pagosPendientes = $f->applyToPagos(DB::table('pagos')->where('pagos.estado', 'PENDIENTE'))
            ->selectRaw('COUNT(*) as cantidad, COALESCE(SUM(pagos.monto), 0) as monto')
            ->first();
        $pagosAnulados = $f->applyToPagos(DB::table('pagos')->where('pagos.estado', 'ANULADO'))
            ->selectRaw('COUNT(*) as cantidad, COALESCE(SUM(pagos.monto), 0) as monto')
            ->first();

        $vendido = (float) $f->applyToVentas(DB::table('ventas')->where('ventas.estado', '<>', 'ANULADO'))
            ->sum('ventas.total');

        return response()->json([
            'saldo_pendiente' => round((float) $deuda->saldo, 2),
            'ventas_con_deuda' => (int) $deuda->ventas,
            'tasa_cobranza' => $vendido > 0 ? round(($vendido - $deuda->saldo) * 100 / $vendido, 1) : 100.0,
            'cuotas_vencidas' => (int) $vencidas->cantidad,
            'monto_cuotas_vencidas' => round((float) $vencidas->monto, 2),
            'cuotas_por_vencer' => (int) $porVencer->cantidad,
            'monto_cuotas_por_vencer' => round((float) $porVencer->monto, 2),
            'pagos_por_validar' => (int) $pagosPendientes->cantidad,
            'monto_pagos_por_validar' => round((float) $pagosPendientes->monto, 2),
            'pagos_anulados' => (int) $pagosAnulados->cantidad,
            'monto_pagos_anulados' => round((float) $pagosAnulados->monto, 2),
        ]);
    }

    /** Antigüedad de la deuda según la fecha de la venta. */
    public function antiguedad(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $this->ventasConDeuda($f)
            ->selectRaw('CASE
                    WHEN DATEDIFF(CURDATE(), ventas.fecha_venta) <= 30 THEN 1
                    WHEN DATEDIFF(CURDATE(), ventas.fecha_venta) <= 60 THEN 2
                    WHEN DATEDIFF(CURDATE(), ventas.fecha_venta) <= 90 THEN 3
                    ELSE 4 END as tramo')
            ->selectRaw('SUM(ventas.saldo_pendiente) as saldo, COUNT(*) as ventas')
            ->groupBy('tramo')
            ->get()
            ->keyBy('tramo');

        $etiquetas = [1 => '0-30 días', 2 => '31-60 días', 3 => '61-90 días', 4 => '+90 días'];

        return response()->json(collect($etiquetas)->map(fn ($etiqueta, $tramo) => [
            'etiqueta' => $etiqueta,
            'valor' => round((float) ($rows[$tramo]->saldo ?? 0), 2),
            'ventas' => (int) ($rows[$tramo]->ventas ?? 0),
        ])->values());
    }

    /** Clientes con mayor saldo pendiente. */
    public function deudores(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $this->ventasConDeuda($f)
            ->join('clientes', 'ventas.cliente_id', '=', 'clientes.id')
            ->select(
                'clientes.nombre_completo',
                'clientes.celular',
                DB::raw('COUNT(*) as ventas'),
                DB::raw('SUM(ventas.saldo_pendiente) as saldo'),
                DB::raw('MIN(ventas.fecha_venta) as desde'),
            )
            ->groupBy('clientes.id', 'clientes.nombre_completo', 'clientes.celular')
            ->orderByDesc('saldo')
            ->limit(15)
            ->get();

        return response()->json($rows->map(fn ($r) => [
            'etiqueta' => $r->nombre_completo,
            'valor' => round((float) $r->saldo, 2),
            'ventas' => (int) $r->ventas,
            'celular' => $r->celular,
            'desde' => $r->desde ? substr($r->desde, 0, 10) : null,
        ])->values());
    }

    /** Próximas cuotas por cobrar (incluye las vencidas no pagadas). */
    public function cuotas(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToVentas(
            DB::table('cronograma_cuotas')
                ->join('ventas', 'cronograma_cuotas.venta_id', '=', 'ventas.id')
                ->join('clientes', 'ventas.cliente_id', '=', 'clientes.id')
                ->where('cronograma_cuotas.estado', '<>', 'PAGADO')
                ->where('ventas.estado', '<>', 'ANULADO')
        )
            ->select(
                'clientes.nombre_completo',
                'clientes.celular',
                'cronograma_cuotas.nro_cuota',
                'cronograma_cuotas.monto_esperado',
                'cronograma_cuotas.fecha_vencimiento',
                'cronograma_cuotas.estado',
            )
            ->orderBy('cronograma_cuotas.fecha_vencimiento')
            ->limit(30)
            ->get();

        $hoy = now()->toDateString();

        return response()->json($rows->map(fn ($r) => [
            'etiqueta' => $r->nombre_completo,
            'valor' => round((float) $r->monto_esperado, 2),
            'cuota' => (int) $r->nro_cuota,
            'celular' => $r->celular,
            'vencimiento' => $r->fecha_vencimiento,
            'vencida' => $r->fecha_vencimiento < $hoy,
            'estado' => $r->estado,
        ])->values());
    }
}
