<?php

namespace App\Http\Controllers\Api\Reportes;

use App\Http\Controllers\Controller;
use Illuminate\Support\Collection;

/**
 * Utilidades compartidas por los controladores de reportes.
 */
abstract class ReporteController extends Controller
{
    protected const MESES = ['', 'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

    /** Convierte una colección de filas a [{etiqueta, valor, ...extras}] con números reales. */
    protected function serie(Collection $rows, string $etiqueta, string $valor, array $extras = []): array
    {
        return $rows->map(function ($r) use ($etiqueta, $valor, $extras) {
            $item = [
                'etiqueta' => (string) ($r->{$etiqueta} ?? 'Sin dato'),
                'valor' => round((float) $r->{$valor}, 2),
            ];
            foreach ($extras as $campo) {
                $item[$campo] = is_numeric($r->{$campo}) ? round((float) $r->{$campo}, 2) : $r->{$campo};
            }

            return $item;
        })->values()->all();
    }

    /**
     * Completa una serie mensual (clave 'YYYY-MM') para que los meses sin
     * movimiento aparezcan con 0 y el eje del gráfico sea continuo.
     */
    protected function serieMensual(Collection $rows, string $clave = 'ym', string $valor = 'total'): array
    {
        if ($rows->isEmpty()) {
            return [];
        }

        $porMes = $rows->keyBy($clave);
        $inicio = \DateTimeImmutable::createFromFormat('!Y-m', $rows->first()->{$clave});
        $fin = \DateTimeImmutable::createFromFormat('!Y-m', $rows->last()->{$clave});

        $resultado = [];
        for ($d = $inicio; $d <= $fin; $d = $d->modify('+1 month')) {
            $ym = $d->format('Y-m');
            $resultado[] = [
                'etiqueta' => self::MESES[(int) $d->format('n')].' '.$d->format('y'),
                'periodo' => $ym,
                'valor' => round((float) ($porMes[$ym]->{$valor} ?? 0), 2),
            ];
        }

        return $resultado;
    }

    /** Fecha desde la cual mostrar series de tiempo cuando no hay periodo filtrado. */
    protected function inicioVentanaMensual(): string
    {
        return now()->startOfMonth()->subMonths(11)->format('Y-m-d 00:00:00');
    }
}
