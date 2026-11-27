<?php

namespace App\Http\Controllers\Api\Reportes;

use App\Support\ReportFilters;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ClientesController extends ReporteController
{
    /** Distritos con más alumnos registrados. */
    public function distritos(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToClientes(
            DB::table('clientes')->join('distritos', 'clientes.distrito_id', '=', 'distritos.id')
        )
            ->select('distritos.nombre', DB::raw('COUNT(clientes.id) as total'))
            ->groupBy('distritos.id', 'distritos.nombre')
            ->orderByDesc('total')
            ->limit(10)
            ->get();

        return response()->json($this->serie($rows, 'nombre', 'total'));
    }

    /** Nuevos alumnos registrados por mes. */
    public function evolucion(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $q = $f->applyToClientes(DB::table('clientes'))
            ->selectRaw("DATE_FORMAT(clientes.fecha_registro, '%Y-%m') as ym, COUNT(*) as total")
            ->whereNotNull('clientes.fecha_registro');

        if (! $f->periodoId) {
            $q->where('clientes.fecha_registro', '>=', $this->inicioVentanaMensual());
        }

        return response()->json($this->serieMensual($q->groupBy('ym')->orderBy('ym')->get()));
    }

    /** Clientes que compraron una sola vez vs. clientes recurrentes. */
    public function fidelizacion(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        // Clientes con compras dentro del filtro, con su total histórico de compras
        $clientes = $f->applyToVentas(DB::table('ventas')->where('ventas.estado', '<>', 'ANULADO'))
            ->select('ventas.cliente_id')
            ->distinct();

        $rows = DB::table('ventas as h')
            ->joinSub($clientes, 'c', 'c.cliente_id', '=', 'h.cliente_id')
            ->where('h.estado', '<>', 'ANULADO')
            ->select('h.cliente_id', DB::raw('COUNT(*) as compras'))
            ->groupBy('h.cliente_id')
            ->get();

        $unaVez = $rows->where('compras', 1)->count();
        $recurrentes = $rows->count() - $unaVez;

        return response()->json([
            ['etiqueta' => 'Una compra', 'valor' => $unaVez],
            ['etiqueta' => 'Recurrentes (2+)', 'valor' => $recurrentes],
        ]);
    }

    /** Clientes con mayor monto comprado. */
    public function top(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToVentas(
            DB::table('ventas')
                ->join('clientes', 'ventas.cliente_id', '=', 'clientes.id')
                ->where('ventas.estado', '<>', 'ANULADO')
        )
            ->select(
                'clientes.nombre_completo',
                DB::raw('COUNT(*) as compras'),
                DB::raw('SUM(ventas.total) as total'),
            )
            ->groupBy('clientes.id', 'clientes.nombre_completo')
            ->orderByDesc('total')
            ->limit(10)
            ->get();

        return response()->json($this->serie($rows, 'nombre_completo', 'total', ['compras']));
    }

    /** Distribución por tipo de documento (DNI, RUC, CE, etc.). */
    public function documentos(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToClientes(DB::table('clientes'))
            ->selectRaw("COALESCE(NULLIF(UPPER(TRIM(clientes.tipo_doc)), ''), 'SIN DATO') as tipo, COUNT(*) as total")
            ->groupBy('tipo')
            ->orderByDesc('total')
            ->get();

        return response()->json($this->serie($rows, 'tipo', 'total'));
    }
}
