<?php

namespace App\Http\Controllers\Api\Reportes;

use App\Support\ReportFilters;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CursosController extends ReporteController
{
    /** Detalle de matrículas (no anuladas) unido a eventos y cursos, con filtros aplicados. */
    private function matriculas(ReportFilters $f): Builder
    {
        return $f->applyToEventos(
            DB::table('detalle_ventas')
                ->join('ventas', 'detalle_ventas.venta_id', '=', 'ventas.id')
                ->join('eventos', 'detalle_ventas.evento_id', '=', 'eventos.id')
                ->join('cursos', 'eventos.curso_id', '=', 'cursos.id')
                ->where('ventas.estado', '<>', 'ANULADO')
        );
    }

    /** Cursos con más alumnos matriculados. */
    public function top(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $this->matriculas($f)
            ->select('cursos.nombre', DB::raw('SUM(detalle_ventas.cantidad) as alumnos'), DB::raw('SUM(detalle_ventas.subtotal) as total'))
            ->groupBy('cursos.id', 'cursos.nombre')
            ->orderByDesc('alumnos')
            ->limit(10)
            ->get();

        return response()->json($this->serie($rows, 'nombre', 'alumnos', ['total']));
    }

    /** Ingresos (subtotal vendido) por categoría de curso. */
    public function categorias(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $this->matriculas($f)
            ->join('categorias', 'cursos.categoria_id', '=', 'categorias.id')
            ->select('categorias.nombre', DB::raw('SUM(detalle_ventas.subtotal) as total'), DB::raw('SUM(detalle_ventas.cantidad) as alumnos'))
            ->groupBy('categorias.id', 'categorias.nombre')
            ->orderByDesc('total')
            ->get();

        return response()->json($this->serie($rows, 'nombre', 'total', ['alumnos']));
    }

    /** Tasa de ocupación por curso (vendidos vs aforo). */
    public function ocupacion(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $q = $f->applyToEventos(
            DB::table('eventos')
                ->join('cursos', 'eventos.curso_id', '=', 'cursos.id')
                ->where('eventos.stock_maximo', '>', 0)
        );

        // Sin periodo elegido se muestran solo los eventos vigentes
        if (! $f->periodoId && ! $f->eventoId) {
            $q->whereIn('eventos.estado', ['ABIERTO', 'LLENO']);
        }

        $rows = $q->select(
            'cursos.nombre',
            DB::raw('SUM(eventos.stock_vendido) as inscritos'),
            DB::raw('SUM(eventos.stock_maximo) as aforo'),
        )
            ->groupBy('cursos.id', 'cursos.nombre')
            ->get()
            ->map(function ($r) {
                $r->porcentaje = $r->aforo > 0 ? $r->inscritos * 100 / $r->aforo : 0;

                return $r;
            })
            ->sortByDesc('porcentaje')
            ->take(10);

        return response()->json($this->serie($rows, 'nombre', 'porcentaje', ['inscritos', 'aforo']));
    }

    /** Alumnos matriculados por sede. */
    public function sedes(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $this->matriculas($f)
            ->join('sedes', 'eventos.sede_id', '=', 'sedes.id')
            ->select('sedes.nombre', DB::raw('SUM(detalle_ventas.cantidad) as alumnos'), DB::raw('SUM(detalle_ventas.subtotal) as total'))
            ->groupBy('sedes.id', 'sedes.nombre')
            ->orderByDesc('alumnos')
            ->get();

        return response()->json($this->serie($rows, 'nombre', 'alumnos', ['total']));
    }

    /** Alumnos matriculados por turno. */
    public function turnos(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $this->matriculas($f)
            ->join('turnos', 'eventos.turno_id', '=', 'turnos.id')
            ->select('turnos.nombre', DB::raw('SUM(detalle_ventas.cantidad) as alumnos'))
            ->groupBy('turnos.id', 'turnos.nombre')
            ->orderBy('turnos.id')
            ->get();

        return response()->json($this->serie($rows, 'nombre', 'alumnos'));
    }

    /** Cantidad de eventos por estado (abierto, lleno, cerrado). */
    public function estados(Request $request): JsonResponse
    {
        $f = ReportFilters::fromRequest($request);

        $rows = $f->applyToEventos(
            DB::table('eventos')->join('cursos', 'eventos.curso_id', '=', 'cursos.id')
        )
            ->select('eventos.estado', DB::raw('COUNT(*) as eventos'))
            ->groupBy('eventos.estado')
            ->orderByDesc('eventos')
            ->get();

        return response()->json($this->serie($rows, 'estado', 'eventos'));
    }
}
