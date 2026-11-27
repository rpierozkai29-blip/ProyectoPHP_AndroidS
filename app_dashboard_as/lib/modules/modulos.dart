import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../theme/app_theme.dart';
import '../widgets/cards.dart';
import '../widgets/charts.dart';
import '../widgets/report_page.dart';

/// Catálogo de módulos de reportes. Para agregar un módulo nuevo basta con
/// crear el endpoint en Laravel y añadir aquí su definición.
final List<ModuloReporte> modulos = [
  resumen,
  ventas,
  vendedores,
  cursos,
  clientes,
  cobranzas,
];

// ---------------------------------------------------------------------------
// 1. RESUMEN GENERAL
// ---------------------------------------------------------------------------
final resumen = ModuloReporte(
  titulo: 'Resumen General',
  menu: 'Resumen',
  descripcion: 'Indicadores clave del negocio',
  icono: Icons.dashboard_rounded,
  endpoints: const {
    'kpis': '/reportes/resumen/kpis',
    'tendencia': '/reportes/ventas/tendencia',
    'top': '/reportes/cursos/top',
  },
  builder: (context, d) {
    final k = d.mapa('kpis');
    return [
      if (k.isNotEmpty) ...[
        SeccionTitulo('Indicadores', subtitulo: '${k['contexto'] ?? ''}'),
        KpiGrid([
          Kpi(
            'Ingresos cobrados',
            Fmt.soles(k['ingresos']),
            Icons.payments_rounded,
            detalle: '${Fmt.entero(k['operaciones_pago'])} pagos',
          ),
          Kpi(
            'Ventas realizadas',
            Fmt.entero(k['nro_ventas']),
            Icons.receipt_long_rounded,
            detalle: Fmt.soles(k['monto_vendido']),
            color: AppTheme.info,
          ),
          Kpi(
            'Ticket promedio',
            Fmt.soles(k['ticket_promedio']),
            Icons.local_offer_rounded,
            color: AppTheme.chart[4],
          ),
          Kpi(
            'Saldo por cobrar',
            Fmt.soles(k['saldo_pendiente']),
            Icons.account_balance_wallet_rounded,
            color: AppTheme.danger,
          ),
          Kpi(
            'Alumnos inscritos',
            Fmt.entero(k['alumnos_inscritos']),
            Icons.groups_rounded,
            color: AppTheme.success,
          ),
          Kpi(
            'Alumnos nuevos',
            Fmt.entero(k['alumnos_nuevos']),
            Icons.person_add_alt_1_rounded,
            detalle: 'Registrados en el periodo',
            color: AppTheme.chart[6],
          ),
          Kpi(
            'Eventos abiertos',
            Fmt.entero(k['eventos_abiertos']),
            Icons.event_available_rounded,
            color: AppTheme.warning,
          ),
          Kpi(
            'Ocupación promedio',
            Fmt.porcentaje(k['ocupacion_promedio']),
            Icons.event_seat_rounded,
            detalle: 'Vendidos vs aforo',
            color: AppTheme.chart[5],
          ),
        ]),
      ] else
        ChartCard(
          titulo: 'Indicadores',
          error: d.error('kpis'),
          child: const SizedBox(),
        ),
      ChartCard(
        titulo: 'Tendencia de ingresos',
        subtitulo: 'Cobros mensuales (S/)',
        error: d.error('tendencia'),
        child: LineaChart(datos: d.lista('tendencia')),
      ),
      ChartCard(
        titulo: 'Top 5 cursos',
        subtitulo: 'Por alumnos matriculados',
        error: d.error('top'),
        child: RankingList(
          datos: d.lista('top'),
          formato: Formato.entero,
          limite: 5,
          detalle: (e) => Fmt.soles(e['total']),
        ),
      ),
    ];
  },
);

// ---------------------------------------------------------------------------
// 2. VENTAS
// ---------------------------------------------------------------------------
final ventas = ModuloReporte(
  titulo: 'Análisis de Ventas',
  menu: 'Ventas',
  descripcion: 'Ingresos, canales y medios de pago',
  icono: Icons.trending_up_rounded,
  endpoints: const {
    'tendencia': '/reportes/ventas/tendencia',
    'metodos': '/reportes/ventas/metodos',
    'origenes': '/reportes/ventas/origenes',
    'medios': '/reportes/ventas/medios',
    'tipos': '/reportes/ventas/tipos',
    'estados': '/reportes/ventas/estados',
  },
  builder: (context, d) => [
    ChartCard(
      titulo: 'Tendencia de ingresos',
      subtitulo: 'Cobros mensuales (S/)',
      error: d.error('tendencia'),
      child: LineaChart(datos: d.lista('tendencia')),
    ),
    ChartCard(
      titulo: 'Métodos de pago',
      subtitulo: 'Monto cobrado por canal de recaudación',
      error: d.error('metodos'),
      child: DonaChart(datos: d.lista('metodos')),
    ),
    ChartCard(
      titulo: 'Origen de captación',
      subtitulo: 'Monto cobrado según el origen de la venta',
      error: d.error('origenes'),
      child: RankingList(datos: d.lista('origenes')),
    ),
    ChartCard(
      titulo: 'Medios de contacto',
      subtitulo: 'N.º de ventas por red social / canal (top 8)',
      error: d.error('medios'),
      child: RankingList(
        datos: d.lista('medios'),
        formato: Formato.entero,
        detalle: (e) => Fmt.soles(e['total']),
      ),
    ),
    ChartCard(
      titulo: 'Tipo de venta',
      subtitulo: 'Del día, seguimiento o recompra',
      error: d.error('tipos'),
      child: DonaChart(datos: d.lista('tipos'), formato: Formato.entero),
    ),
    ChartCard(
      titulo: 'Estado de las ventas',
      subtitulo: 'Cantidad de ventas por estado de pago',
      error: d.error('estados'),
      child: BarrasChart(datos: d.lista('estados')),
    ),
  ],
);

// ---------------------------------------------------------------------------
// 3. VENDEDORES
// ---------------------------------------------------------------------------
final vendedores = ModuloReporte(
  titulo: 'Equipo Comercial',
  menu: 'Vendedores',
  descripcion: 'Desempeño por asesor de ventas',
  icono: Icons.support_agent_rounded,
  endpoints: const {
    'ranking': '/reportes/vendedores/ranking',
    'evolucion': '/reportes/vendedores/evolucion',
    'anulaciones': '/reportes/vendedores/anulaciones',
  },
  builder: (context, d) {
    final ranking = d.lista('ranking');
    final total = ranking.fold<double>(0, (s, e) => s + Fmt.n(e['valor']));
    final nVentas = ranking.fold<double>(0, (s, e) => s + Fmt.n(e['ventas']));
    final lider = ranking.isNotEmpty
        ? Fmt.nombre(ranking.first['etiqueta'])
        : '-';

    return [
      KpiGrid([
        Kpi('Total vendido', Fmt.soles(total), Icons.point_of_sale_rounded),
        Kpi(
          'Ventas cerradas',
          Fmt.entero(nVentas),
          Icons.handshake_rounded,
          color: AppTheme.info,
        ),
        Kpi(
          'Asesores con ventas',
          Fmt.entero(ranking.length),
          Icons.badge_rounded,
          color: AppTheme.chart[4],
        ),
        Kpi(
          'Mejor asesor',
          lider,
          Icons.emoji_events_rounded,
          color: AppTheme.warning,
        ),
      ]),
      ChartCard(
        titulo: 'Ranking de asesores',
        subtitulo: 'Monto vendido (ventas no anuladas)',
        error: d.error('ranking'),
        child: RankingList(
          datos: ranking,
          detalle: (e) =>
              '${Fmt.entero(e['ventas'])} ventas · Ticket ${Fmt.soles(e['ticket_promedio'], decimales: 0)}'
              '${e['activo'] == false ? ' · Inactivo' : ''}',
        ),
      ),
      ChartCard(
        titulo: 'Efectividad de cobro por asesor',
        subtitulo: 'Saldo pendiente de sus ventas',
        error: d.error('ranking'),
        child: RankingList(
          datos:
              ([...ranking]..sort(
                    (a, b) =>
                        Fmt.n(b['pendiente']).compareTo(Fmt.n(a['pendiente'])),
                  ))
                  .where((e) => Fmt.n(e['pendiente']) > 0)
                  .map((e) => {...e, 'valor': e['pendiente']})
                  .toList(),
          detalle: (e) {
            final v = Fmt.n(e['cobrado']) + Fmt.n(e['pendiente']);
            return 'Cobrado ${v > 0 ? Fmt.porcentaje(Fmt.n(e['cobrado']) * 100 / v) : '-'} de lo vendido';
          },
        ),
      ),
      ChartCard(
        titulo: 'Ventas mensuales del equipo',
        subtitulo: 'Cantidad de ventas cerradas por mes',
        error: d.error('evolucion'),
        child: LineaChart(
          datos: d.lista('evolucion'),
          formato: Formato.entero,
          color: AppTheme.info,
        ),
      ),
      ChartCard(
        titulo: 'Ventas anuladas por asesor',
        subtitulo: 'Control de calidad comercial',
        error: d.error('anulaciones'),
        child: d.lista('anulaciones').isEmpty
            ? const MensajeVacio(
                'No hay ventas anuladas. ¡Excelente!',
                icono: Icons.verified_rounded,
              )
            : RankingList(
                datos: d.lista('anulaciones'),
                formato: Formato.entero,
                detalle: (e) => Fmt.soles(e['total']),
              ),
      ),
    ];
  },
);

// ---------------------------------------------------------------------------
// 4. CURSOS
// ---------------------------------------------------------------------------
final cursos = ModuloReporte(
  titulo: 'Rendimiento de Cursos',
  menu: 'Cursos',
  descripcion: 'Matrículas, ocupación, sedes y turnos',
  icono: Icons.menu_book_rounded,
  endpoints: const {
    'top': '/reportes/cursos/top',
    'categorias': '/reportes/cursos/categorias',
    'ocupacion': '/reportes/cursos/ocupacion',
    'sedes': '/reportes/cursos/sedes',
    'turnos': '/reportes/cursos/turnos',
    'estados': '/reportes/cursos/estados',
  },
  builder: (context, d) => [
    ChartCard(
      titulo: 'Cursos más vendidos',
      subtitulo: 'Alumnos matriculados (top 10)',
      error: d.error('top'),
      child: RankingList(
        datos: d.lista('top'),
        formato: Formato.entero,
        detalle: (e) => Fmt.soles(e['total']),
      ),
    ),
    ChartCard(
      titulo: 'Ingresos por categoría',
      subtitulo: 'Monto vendido por línea de cursos',
      error: d.error('categorias'),
      child: DonaChart(datos: d.lista('categorias')),
    ),
    ChartCard(
      titulo: 'Tasa de ocupación',
      subtitulo: 'Inscritos vs aforo máximo (eventos vigentes o del periodo)',
      error: d.error('ocupacion'),
      child: RankingList(
        datos: d.lista('ocupacion'),
        formato: Formato.porcentaje,
        comoOcupacion: true,
        detalle: (e) =>
            '${Fmt.entero(e['inscritos'])} de ${Fmt.entero(e['aforo'])} cupos',
      ),
    ),
    ChartCard(
      titulo: 'Alumnos por sede',
      error: d.error('sedes'),
      child: DonaChart(datos: d.lista('sedes'), formato: Formato.entero),
    ),
    ChartCard(
      titulo: 'Alumnos por turno',
      error: d.error('turnos'),
      child: BarrasChart(datos: d.lista('turnos')),
    ),
    ChartCard(
      titulo: 'Estado de los eventos',
      subtitulo: 'Abiertos, llenos y cerrados',
      error: d.error('estados'),
      child: BarrasChart(datos: d.lista('estados')),
    ),
  ],
);

// ---------------------------------------------------------------------------
// 5. CLIENTES
// ---------------------------------------------------------------------------
final clientes = ModuloReporte(
  titulo: 'Métricas de Clientes',
  menu: 'Clientes',
  descripcion: 'Captación, ubicación y fidelización',
  icono: Icons.people_alt_rounded,
  endpoints: const {
    'evolucion': '/reportes/clientes/evolucion',
    'fidelizacion': '/reportes/clientes/fidelizacion',
    'distritos': '/reportes/clientes/distritos',
    'top': '/reportes/clientes/top',
    'documentos': '/reportes/clientes/documentos',
  },
  builder: (context, d) => [
    ChartCard(
      titulo: 'Nuevos alumnos por mes',
      subtitulo: 'Clientes registrados',
      error: d.error('evolucion'),
      child: LineaChart(
        datos: d.lista('evolucion'),
        formato: Formato.entero,
        color: AppTheme.success,
      ),
    ),
    ChartCard(
      titulo: 'Fidelización',
      subtitulo: 'Clientes con una sola compra vs. recurrentes',
      error: d.error('fidelizacion'),
      child: DonaChart(datos: d.lista('fidelizacion'), formato: Formato.entero),
    ),
    ChartCard(
      titulo: 'Distritos con más alumnos',
      subtitulo: 'Top 10 (clientes con distrito registrado)',
      error: d.error('distritos'),
      child: RankingList(datos: d.lista('distritos'), formato: Formato.entero),
    ),
    ChartCard(
      titulo: 'Mejores clientes',
      subtitulo: 'Mayor monto comprado (top 10)',
      error: d.error('top'),
      child: RankingList(
        datos: d.lista('top'),
        detalle: (e) => '${Fmt.entero(e['compras'])} compra(s)',
      ),
    ),
    ChartCard(
      titulo: 'Tipo de documento',
      error: d.error('documentos'),
      child: DonaChart(datos: d.lista('documentos'), formato: Formato.entero),
    ),
  ],
);

// ---------------------------------------------------------------------------
// 6. COBRANZAS
// ---------------------------------------------------------------------------
final cobranzas = ModuloReporte(
  titulo: 'Cobranzas',
  menu: 'Cobranzas',
  descripcion: 'Deuda, cuotas y pagos por validar',
  icono: Icons.account_balance_wallet_rounded,
  endpoints: const {
    'kpis': '/reportes/cobranzas/kpis',
    'antiguedad': '/reportes/cobranzas/antiguedad',
    'deudores': '/reportes/cobranzas/deudores',
    'cuotas': '/reportes/cobranzas/cuotas',
  },
  builder: (context, d) {
    final k = d.mapa('kpis');
    return [
      if (k.isNotEmpty)
        KpiGrid([
          Kpi(
            'Saldo por cobrar',
            Fmt.soles(k['saldo_pendiente']),
            Icons.account_balance_wallet_rounded,
            detalle: '${Fmt.entero(k['ventas_con_deuda'])} ventas con deuda',
            color: AppTheme.danger,
          ),
          Kpi(
            'Tasa de cobranza',
            Fmt.porcentaje(k['tasa_cobranza']),
            Icons.percent_rounded,
            detalle: 'Cobrado / vendido',
            color: AppTheme.success,
          ),
          Kpi(
            'Cuotas vencidas',
            Fmt.entero(k['cuotas_vencidas']),
            Icons.event_busy_rounded,
            detalle: Fmt.soles(k['monto_cuotas_vencidas']),
            color: AppTheme.warning,
          ),
          Kpi(
            'Vencen en 30 días',
            Fmt.entero(k['cuotas_por_vencer']),
            Icons.schedule_rounded,
            detalle: Fmt.soles(k['monto_cuotas_por_vencer']),
            color: AppTheme.info,
          ),
          Kpi(
            'Pagos por validar',
            Fmt.entero(k['pagos_por_validar']),
            Icons.hourglass_top_rounded,
            detalle: Fmt.soles(k['monto_pagos_por_validar']),
            color: AppTheme.chart[4],
          ),
          Kpi(
            'Pagos anulados',
            Fmt.entero(k['pagos_anulados']),
            Icons.block_rounded,
            detalle: Fmt.soles(k['monto_pagos_anulados']),
            color: AppTheme.textMuted,
          ),
        ])
      else
        ChartCard(
          titulo: 'Indicadores',
          error: d.error('kpis'),
          child: const SizedBox(),
        ),
      ChartCard(
        titulo: 'Antigüedad de la deuda',
        subtitulo: 'Saldo pendiente según días desde la venta',
        error: d.error('antiguedad'),
        child: BarrasChart(
          datos: d.lista('antiguedad'),
          formato: Formato.soles,
          color: AppTheme.danger,
        ),
      ),
      ChartCard(
        titulo: 'Principales deudores',
        subtitulo: 'Clientes con mayor saldo pendiente',
        error: d.error('deudores'),
        child: ListadoDetalle(
          datos: d.lista('deudores'),
          vacio: 'No hay deudas pendientes.',
          subtitulo: (e) => [
            '${Fmt.entero(e['ventas'])} venta(s)',
            if ('${e['celular'] ?? ''}'.trim().isNotEmpty)
              'Cel. ${e['celular']}',
            if (e['desde'] != null) 'desde ${Fmt.fecha(e['desde'])}',
          ].join(' · '),
          monto: (e) => Fmt.soles(e['valor']),
        ),
      ),
      ChartCard(
        titulo: 'Cronograma de cuotas',
        subtitulo: 'Cuotas no pagadas, por fecha de vencimiento',
        error: d.error('cuotas'),
        child: ListadoDetalle(
          datos: d.lista('cuotas'),
          vacio: 'No hay cuotas pendientes.',
          subtitulo: (e) => [
            'Cuota ${e['cuota']} · vence ${Fmt.fecha(e['vencimiento'])}',
            if ('${e['celular'] ?? ''}'.trim().isNotEmpty)
              'Cel. ${e['celular']}',
          ].join(' · '),
          monto: (e) => Fmt.soles(e['valor']),
          resaltar: (e) => e['vencida'] == true,
        ),
      ),
    ];
  },
);
