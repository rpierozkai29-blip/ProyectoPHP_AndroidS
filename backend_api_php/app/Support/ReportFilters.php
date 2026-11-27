<?php

namespace App\Support;

use Illuminate\Database\Query\Builder;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Filtros globales del panel analítico (periodo, categoría y evento).
 *
 * Centraliza la forma en que cada filtro se aplica a las distintas tablas
 * para que todos los reportes respondan de manera coherente.
 */
class ReportFilters
{
    public ?int $periodoId;

    public ?int $categoriaId;

    public ?int $eventoId;

    private ?object $periodo = null;

    private bool $periodoCargado = false;

    public function __construct(?int $periodoId = null, ?int $categoriaId = null, ?int $eventoId = null)
    {
        $this->periodoId = $periodoId;
        $this->categoriaId = $categoriaId;
        $this->eventoId = $eventoId;
    }

    public static function fromRequest(Request $request): self
    {
        $data = $request->validate([
            'periodo_id' => 'nullable|integer|min:1',
            'categoria_id' => 'nullable|integer|min:1',
            'evento_id' => 'nullable|integer|min:1',
        ]);

        return new self(
            isset($data['periodo_id']) ? (int) $data['periodo_id'] : null,
            isset($data['categoria_id']) ? (int) $data['categoria_id'] : null,
            isset($data['evento_id']) ? (int) $data['evento_id'] : null,
        );
    }

    public function hasCursoFilter(): bool
    {
        return $this->categoriaId !== null || $this->eventoId !== null;
    }

    public function hasAny(): bool
    {
        return $this->periodoId !== null || $this->hasCursoFilter();
    }

    /** Registro del periodo seleccionado (fecha_inicio / fecha_fin). */
    public function periodo(): ?object
    {
        if (! $this->periodoCargado) {
            $this->periodo = $this->periodoId
                ? DB::table('periodos')->where('id', $this->periodoId)->first()
                : null;
            $this->periodoCargado = true;
        }

        return $this->periodo;
    }

    /** Rango [inicio, fin] del periodo seleccionado, o null si no hay periodo. */
    public function rangoPeriodo(): ?array
    {
        $p = $this->periodo();

        return $p ? [$p->fecha_inicio.' 00:00:00', $p->fecha_fin.' 23:59:59'] : null;
    }

    /** Pagos: periodo del pago + (categoría/evento) a través del detalle de la venta. */
    public function applyToPagos(Builder $q, string $alias = 'pagos'): Builder
    {
        if ($this->periodoId) {
            $q->where("$alias.periodo_id", $this->periodoId);
        }

        if ($this->hasCursoFilter()) {
            $q->whereExists(function ($sub) use ($alias) {
                $sub->select(DB::raw(1))
                    ->from('detalle_ventas as f_dv')
                    ->join('eventos as f_ev', 'f_dv.evento_id', '=', 'f_ev.id')
                    ->join('cursos as f_cu', 'f_ev.curso_id', '=', 'f_cu.id')
                    ->whereColumn('f_dv.venta_id', "$alias.venta_id");
                $this->applyCursoConditions($sub, 'f_ev', 'f_cu');
            });
        }

        return $q;
    }

    /** Ventas: se filtran por los eventos (periodo/categoría/evento) que contienen. */
    public function applyToVentas(Builder $q, string $alias = 'ventas'): Builder
    {
        if ($this->hasAny()) {
            $q->whereExists(function ($sub) use ($alias) {
                $sub->select(DB::raw(1))
                    ->from('detalle_ventas as f_dv')
                    ->join('eventos as f_ev', 'f_dv.evento_id', '=', 'f_ev.id')
                    ->join('cursos as f_cu', 'f_ev.curso_id', '=', 'f_cu.id')
                    ->whereColumn('f_dv.venta_id', "$alias.id");
                if ($this->periodoId) {
                    $sub->where('f_ev.periodo_id', $this->periodoId);
                }
                $this->applyCursoConditions($sub, 'f_ev', 'f_cu');
            });
        }

        return $q;
    }

    /** Consultas que ya tienen unidas las tablas eventos y cursos. */
    public function applyToEventos(Builder $q, string $evento = 'eventos', string $curso = 'cursos'): Builder
    {
        if ($this->periodoId) {
            $q->where("$evento.periodo_id", $this->periodoId);
        }
        $this->applyCursoConditions($q, $evento, $curso);

        return $q;
    }

    /**
     * Clientes: el periodo filtra por fecha de registro; la categoría/evento
     * exige que el cliente tenga al menos una matrícula que cumpla el filtro.
     */
    public function applyToClientes(Builder $q, string $alias = 'clientes', bool $usarPeriodo = true): Builder
    {
        if ($usarPeriodo && ($rango = $this->rangoPeriodo())) {
            $q->whereBetween("$alias.fecha_registro", $rango);
        }

        if ($this->hasCursoFilter()) {
            $q->whereExists(function ($sub) use ($alias) {
                $sub->select(DB::raw(1))
                    ->from('ventas as f_v')
                    ->join('detalle_ventas as f_dv', 'f_v.id', '=', 'f_dv.venta_id')
                    ->join('eventos as f_ev', 'f_dv.evento_id', '=', 'f_ev.id')
                    ->join('cursos as f_cu', 'f_ev.curso_id', '=', 'f_cu.id')
                    ->whereColumn('f_v.cliente_id', "$alias.id")
                    ->where('f_v.estado', '<>', 'ANULADO');
                $this->applyCursoConditions($sub, 'f_ev', 'f_cu');
            });
        }

        return $q;
    }

    public function toArray(): array
    {
        return [
            'periodo_id' => $this->periodoId,
            'categoria_id' => $this->categoriaId,
            'evento_id' => $this->eventoId,
        ];
    }

    private function applyCursoConditions($q, string $evento, string $curso): void
    {
        if ($this->categoriaId) {
            $q->where("$curso.categoria_id", $this->categoriaId);
        }
        if ($this->eventoId) {
            $q->where("$evento.id", $this->eventoId);
        }
    }
}
