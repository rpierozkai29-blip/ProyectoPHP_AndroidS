import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../theme/app_theme.dart';
import 'cards.dart';

/// Cómo mostrar los valores de una serie.
enum Formato { soles, entero, porcentaje }

String formatear(dynamic v, Formato f) => switch (f) {
  Formato.soles => Fmt.soles(v),
  Formato.entero => Fmt.entero(v),
  Formato.porcentaje => Fmt.porcentaje(v),
};

String formatearCorto(dynamic v, Formato f) => switch (f) {
  Formato.soles => Fmt.compacto(v, prefijo: 'S/ '),
  Formato.entero => Fmt.compacto(v),
  Formato.porcentaje => Fmt.porcentaje(v),
};

const _estiloEje = TextStyle(fontSize: 10, color: AppTheme.textMuted);

/// Gráfico de línea/área para series mensuales ({etiqueta, valor}).
class LineaChart extends StatelessWidget {
  final List<Map<String, dynamic>> datos;
  final Formato formato;
  final Color color;

  const LineaChart({
    super.key,
    required this.datos,
    this.formato = Formato.soles,
    this.color = AppTheme.primary,
  });

  @override
  Widget build(BuildContext context) {
    if (datos.isEmpty) {
      return const MensajeVacio('Sin movimientos para los filtros elegidos.');
    }

    final spots = [
      for (var i = 0; i < datos.length; i++)
        FlSpot(i.toDouble(), Fmt.n(datos[i]['valor'])),
    ];
    final maxY = spots.map((s) => s.y).fold<double>(0, math.max);
    final paso = math.max(1, (datos.length / 6).ceil());

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY == 0 ? 1 : maxY * 1.15,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Colors.grey.shade200, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  if (value == meta.max || value == 0) {
                    return const SizedBox.shrink();
                  }
                  return Text(Fmt.compacto(value), style: _estiloEje);
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (value != i ||
                      i < 0 ||
                      i >= datos.length ||
                      i % paso != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${datos[i]['etiqueta']}', style: _estiloEje),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppTheme.textDark,
              getTooltipItems: (spots) => spots
                  .map(
                    (s) => LineTooltipItem(
                      '${datos[s.x.toInt()]['etiqueta']}\n${formatear(s.y, formato)}',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(show: datos.length <= 12),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.25),
                    color.withValues(alpha: 0.02),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gráfico de barras verticales para pocas categorías (turnos, tramos, etc.).
class BarrasChart extends StatelessWidget {
  final List<Map<String, dynamic>> datos;
  final Formato formato;
  final Color? color;

  const BarrasChart({
    super.key,
    required this.datos,
    this.formato = Formato.entero,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (datos.isEmpty) {
      return const MensajeVacio('Sin datos para los filtros elegidos.');
    }

    final maxY = datos.map((d) => Fmt.n(d['valor'])).fold<double>(0, math.max);

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxY == 0 ? 1 : maxY * 1.2,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Colors.grey.shade200, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  if (value == meta.max || value == 0) {
                    return const SizedBox.shrink();
                  }
                  return Text(Fmt.compacto(value), style: _estiloEje);
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= datos.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${datos[i]['etiqueta']}',
                      style: _estiloEje.copyWith(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppTheme.textDark,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${datos[group.x]['etiqueta']}\n${formatear(rod.toY, formato)}',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < datos.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: Fmt.n(datos[i]['valor']),
                    color: color ?? AppTheme.chartColor(i),
                    width: datos.length > 6 ? 14 : 26,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Gráfico de dona con leyenda (valor y % de participación).
class DonaChart extends StatefulWidget {
  final List<Map<String, dynamic>> datos;
  final Formato formato;

  /// Agrupa en "Otros" a partir de este número de categorías.
  final int maxCategorias;

  const DonaChart({
    super.key,
    required this.datos,
    this.formato = Formato.soles,
    this.maxCategorias = 6,
  });

  @override
  State<DonaChart> createState() => _DonaChartState();
}

class _DonaChartState extends State<DonaChart> {
  int _tocado = -1;

  List<Map<String, dynamic>> get _datos {
    final d = widget.datos.where((e) => Fmt.n(e['valor']) > 0).toList();
    if (d.length <= widget.maxCategorias) return d;
    final principales = d.take(widget.maxCategorias - 1).toList();
    final otros = d
        .skip(widget.maxCategorias - 1)
        .fold<double>(0, (s, e) => s + Fmt.n(e['valor']));
    return [
      ...principales,
      {'etiqueta': 'Otros', 'valor': otros},
    ];
  }

  @override
  Widget build(BuildContext context) {
    final datos = _datos;
    if (datos.isEmpty) {
      return const MensajeVacio('Sin datos para los filtros elegidos.');
    }

    final total = datos.fold<double>(0, (s, e) => s + Fmt.n(e['valor']));

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 52,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, resp) {
                      setState(() {
                        _tocado =
                            (event.isInterestedForInteractions &&
                                resp?.touchedSection != null)
                            ? resp!.touchedSection!.touchedSectionIndex
                            : -1;
                      });
                    },
                  ),
                  sections: [
                    for (var i = 0; i < datos.length; i++)
                      PieChartSectionData(
                        value: Fmt.n(datos[i]['valor']),
                        color: AppTheme.chartColor(i),
                        radius: i == _tocado ? 40 : 32,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                  ),
                  Text(
                    formatearCorto(total, widget.formato),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: AppTheme.textDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < datos.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppTheme.chartColor(i),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    Fmt.nombre(datos[i]['etiqueta']),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textDark,
                      fontWeight: i == _tocado
                          ? FontWeight.bold
                          : FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  formatear(datos[i]['valor'], widget.formato),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                SizedBox(
                  width: 52,
                  child: Text(
                    total > 0
                        ? Fmt.porcentaje(Fmt.n(datos[i]['valor']) * 100 / total)
                        : '-',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Ranking con barras horizontales; ideal para nombres largos en teléfono.
class RankingList extends StatelessWidget {
  final List<Map<String, dynamic>> datos;
  final Formato formato;

  /// Texto secundario opcional por fila.
  final String Function(Map<String, dynamic> item)? detalle;

  /// En modo porcentaje la barra se dibuja contra 100% y se colorea por nivel.
  final bool comoOcupacion;
  final int? limite;

  const RankingList({
    super.key,
    required this.datos,
    this.formato = Formato.soles,
    this.detalle,
    this.comoOcupacion = false,
    this.limite,
  });

  Color _colorOcupacion(double p) {
    if (p >= 90) return AppTheme.success;
    if (p >= 60) return AppTheme.info;
    if (p >= 30) return AppTheme.warning;
    return AppTheme.danger;
  }

  @override
  Widget build(BuildContext context) {
    final items = limite != null ? datos.take(limite!).toList() : datos;
    if (items.isEmpty) {
      return const MensajeVacio('Sin datos para los filtros elegidos.');
    }

    final maxV = items.map((e) => Fmt.n(e['valor'])).fold<double>(0, math.max);

    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _fila(i, items[i], maxV),
        ],
      ],
    );
  }

  Widget _fila(int i, Map<String, dynamic> item, double maxV) {
    final v = Fmt.n(item['valor']);
    final double fraccion = comoOcupacion
        ? (v / 100).clamp(0.0, 1.0)
        : (maxV > 0 ? (v / maxV).clamp(0.0, 1.0) : 0.0);
    final color = comoOcupacion ? _colorOcupacion(v) : AppTheme.primary;
    final sub = detalle?.call(item);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '${i + 1}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textMuted,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Fmt.nombre(item['etiqueta']),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                  ),
                  if (sub != null && sub.isNotEmpty)
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatear(v, formato),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: comoOcupacion ? color : AppTheme.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraccion,
              minHeight: 8,
              backgroundColor: Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}

/// Listado tipo tabla (deudores, cuotas) con resaltado opcional.
class ListadoDetalle extends StatelessWidget {
  final List<Map<String, dynamic>> datos;
  final String Function(Map<String, dynamic> item) subtitulo;
  final String Function(Map<String, dynamic> item) monto;
  final bool Function(Map<String, dynamic> item)? resaltar;
  final String textoResaltado;
  final String vacio;

  const ListadoDetalle({
    super.key,
    required this.datos,
    required this.subtitulo,
    required this.monto,
    this.resaltar,
    this.textoResaltado = 'VENCIDA',
    this.vacio = 'No hay registros.',
  });

  @override
  Widget build(BuildContext context) {
    if (datos.isEmpty) {
      return MensajeVacio(vacio, icono: Icons.check_circle_outline_rounded);
    }

    return Column(
      children: [
        for (var i = 0; i < datos.length; i++) ...[
          if (i > 0) Divider(height: 20, color: Colors.grey.shade200),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Fmt.nombre(datos[i]['etiqueta']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitulo(datos[i]),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    monto(datos[i]),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  if (resaltar?.call(datos[i]) ?? false)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        textoResaltado,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.danger,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }
}
