<?php

namespace App\Http\Controllers\Api\Reportes;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class FiltrosController extends ReporteController
{
    /** Catálogos para el panel de filtros. */
    public function base(): JsonResponse
    {
        return response()->json([
            'periodos' => DB::table('periodos')
                ->select('id', 'nombre', 'estado', 'fecha_inicio', 'fecha_fin')
                ->orderByDesc('fecha_inicio')
                ->get(),
            'categorias' => DB::table('categorias')
                ->select('id', 'nombre')
                ->orderBy('nombre')
                ->get(),
        ]);
    }

    /** Eventos (curso + fecha) que cumplen con el periodo/categoría elegidos. */
    public function eventos(Request $request): JsonResponse
    {
        $data = $request->validate([
            'periodo_id' => 'nullable|integer|min:1',
            'categoria_id' => 'nullable|integer|min:1',
        ]);

        $q = DB::table('eventos')
            ->join('cursos', 'eventos.curso_id', '=', 'cursos.id')
            ->select('eventos.id', 'eventos.nombre_evento', 'eventos.fecha_evento', 'eventos.estado');

        if (! empty($data['periodo_id'])) {
            $q->where('eventos.periodo_id', $data['periodo_id']);
        }
        if (! empty($data['categoria_id'])) {
            $q->where('cursos.categoria_id', $data['categoria_id']);
        }

        return response()->json($q->orderByDesc('eventos.fecha_evento')->orderByDesc('eventos.id')->get());
    }
}
