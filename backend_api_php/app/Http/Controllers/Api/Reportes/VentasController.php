<?php

namespace App\Http\Controllers\Api\Reportes;

use App\Support\ReportFilters;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class VentasController extends ReporteController
{
    /** Ingresos cobrados por mes (últimos 12 meses o el periodo elegido). */
    public function tendencia(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $q = $f->applyToPagos(DB::table('pagos')->where('pagos.estado', 'PAGADO'))
            ->selectRaw("DATE_FORMAT(pagos.fecha_pago, '%Y-%m') as ym, SUM(pagos.monto) as total")
            ->whereNotNull('pagos.fecha_pago');

        if (! $f->periodoId) {
            $q->where('pagos.fecha_pago', '>=', $this->inicioVentanaMensual());
        }

        return response()->json($this->serieMensual($q->groupBy('ym')->orderBy('ym')->get()));
    }

    /** Ingresos por método de pago (unifica variantes como "Mercado Pago"/"MercadoPago"). */
    public function metodos(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToPagos(DB::table('pagos')->where('pagos.estado', 'PAGADO'))
            ->selectRaw("UPPER(REPLACE(TRIM(COALESCE(pagos.metodo_pago, 'SIN MÉTODO')), ' ', '')) as clave")
            ->selectRaw('MIN(pagos.metodo_pago) as nombre, SUM(pagos.monto) as total, COUNT(*) as operaciones')
            ->groupBy('clave')
            ->orderByDesc('total')
            ->get();

        return response()->json($this->serie($rows, 'nombre', 'total', ['operaciones']));
    }

    /** Ingresos por origen de captación. */
    public function origenes(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToPagos(
            DB::table('pagos')
                ->join('ventas', 'pagos.venta_id', '=', 'ventas.id')
                ->leftJoin('origenes_venta', 'ventas.origen_id', '=', 'origenes_venta.id')
                ->where('pagos.estado', 'PAGADO')
        )
            ->selectRaw("COALESCE(origenes_venta.nombre, 'SIN REGISTRAR') as origen, SUM(pagos.monto) as total")
            ->groupBy('origen')
            ->orderByDesc('total')
            ->get();

        return response()->json($this->serie($rows, 'origen', 'total'));
    }

    /** Ventas por medio/canal (Facebook, TikTok, WhatsApp, etc.). */
    public function medios(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToVentas(
            DB::table('ventas')
                ->join('medios_venta', 'ventas.medio_id', '=', 'medios_venta.id')
                ->where('ventas.estado', '<>', 'ANULADO')
        )
            ->select('medios_venta.nombre as medio', DB::raw('COUNT(*) as ventas'), DB::raw('SUM(ventas.total) as total'))
            ->groupBy('medios_venta.nombre')
            ->orderByDesc('ventas')
            ->limit(8)
            ->get();

        return response()->json($this->serie($rows, 'medio', 'ventas', ['total']));
    }

    /** Ventas por tipo (del día, seguimiento, recompra). */
    public function tipos(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToVentas(
            DB::table('ventas')
                ->leftJoin('tipos_venta', 'ventas.tipo_venta_id', '=', 'tipos_venta.id')
                ->where('ventas.estado', '<>', 'ANULADO')
        )
            ->selectRaw("COALESCE(tipos_venta.nombre, 'SIN REGISTRAR') as tipo, COUNT(*) as ventas, SUM(ventas.total) as total")
            ->groupBy('tipo')
            ->orderByDesc('ventas')
            ->get();

        return response()->json($this->serie($rows, 'tipo', 'ventas', ['total']));
    }

    /** Cantidad de ventas por estado (pagado, parcial, pendiente, anulado). */
    public function estados(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToVentas(DB::table('ventas'))
            ->select('ventas.estado', DB::raw('COUNT(*) as ventas'), DB::raw('SUM(ventas.total) as total'))
            ->groupBy('ventas.estado')
            ->orderByDesc('ventas')
            ->get();

        return response()->json($this->serie($rows, 'estado', 'ventas', ['total']));
    }
}
