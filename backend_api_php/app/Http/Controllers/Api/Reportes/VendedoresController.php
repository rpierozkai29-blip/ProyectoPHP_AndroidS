<?php

namespace App\Http\Controllers\Api\Reportes;

use App\Support\ReportFilters;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class VendedoresController extends ReporteController
{
    /** Ranking de asesores por monto vendido. */
    public function ranking(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToVentas(
            DB::table('ventas')
                ->join('usuarios', 'ventas.usuario_id', '=', 'usuarios.id')
                ->where('ventas.estado', '<>', 'ANULADO')
        )
            ->select(
                'usuarios.id',
                'usuarios.nombre',
                'usuarios.activo',
                DB::raw('COUNT(*) as ventas'),
                DB::raw('SUM(ventas.total) as total'),
                DB::raw('SUM(ventas.total - ventas.saldo_pendiente) as cobrado'),
                DB::raw('SUM(ventas.saldo_pendiente) as pendiente'),
            )
            ->groupBy('usuarios.id', 'usuarios.nombre', 'usuarios.activo')
            ->orderByDesc('total')
            ->get();

        return response()->json($rows->map(fn ($r) => [
            'id' => (int) $r->id,
            'etiqueta' => $r->nombre,
            'activo' => (bool) $r->activo,
            'ventas' => (int) $r->ventas,
            'valor' => round((float) $r->total, 2),
            'cobrado' => round((float) $r->cobrado, 2),
            'pendiente' => round((float) $r->pendiente, 2),
            'ticket_promedio' => $r->ventas > 0 ? round($r->total / $r->ventas, 2) : 0.0,
        ])->values());
    }

    /** Ventas mensuales del equipo comercial (cantidad de operaciones). */
    public function evolucion(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $q = $f->applyToVentas(DB::table('ventas')->where('ventas.estado', '<>', 'ANULADO'))
            ->selectRaw("DATE_FORMAT(ventas.fecha_venta, '%Y-%m') as ym, COUNT(*) as total")
            ->whereNotNull('ventas.fecha_venta');

        if (! $f->periodoId) {
            $q->where('ventas.fecha_venta', '>=', $this->inicioVentanaMensual());
        }

        return response()->json($this->serieMensual($q->groupBy('ym')->orderBy('ym')->get()));
    }

    /** Anulaciones por asesor (control de calidad comercial). */
    public function anulaciones(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToVentas(
            DB::table('ventas')
                ->join('usuarios', 'ventas.usuario_id', '=', 'usuarios.id')
                ->where('ventas.estado', 'ANULADO')
        )
            ->select('usuarios.nombre', DB::raw('COUNT(*) as ventas'), DB::raw('SUM(ventas.total) as total'))
            ->groupBy('usuarios.nombre')
            ->orderByDesc('ventas')
            ->get();

        return response()->json($this->serie($rows, 'nombre', 'ventas', ['total']));
    }
}
