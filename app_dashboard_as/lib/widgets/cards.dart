import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Título de sección dentro de un módulo.
class SeccionTitulo extends StatelessWidget {
  final String texto;
  final String? subtitulo;

  const SeccionTitulo(this.texto, {super.key, this.subtitulo});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texto.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: AppTheme.primary,
            ),
          ),
          if (subtitulo != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitulo!,
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dato de un indicador clave.
class Kpi {
  final String titulo;
  final String valor;
  final IconData icono;
  final String? detalle;
  final Color color;

  const Kpi(
    this.titulo,
    this.valor,
    this.icono, {
    this.detalle,
    this.color = AppTheme.primary,
  });
}

/// Grilla adaptable de indicadores (2 columnas en teléfono, 3 en tablet).
class KpiGrid extends StatelessWidget {
  final List<Kpi> kpis;

  const KpiGrid(this.kpis, {super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const espacio = 12.0;
        final columnas = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 600
            ? 3
            : 2;
        final ancho =
            (constraints.maxWidth - espacio * (columnas - 1)) / columnas;
        return Wrap(
          spacing: espacio,
          runSpacing: espacio,
          children: [
            for (final k in kpis) SizedBox(width: ancho, child: _KpiCard(k)),
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  final Kpi kpi;

  const _KpiCard(this.kpi);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: kpi.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(kpi.icono, size: 22, color: kpi.color),
            ),
            const SizedBox(height: 10),
            Text(
              kpi.titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                kpi.valor,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textDark,
                ),
              ),
            ),
            if (kpi.detalle != null) ...[
              const SizedBox(height: 2),
              Text(
                kpi.detalle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tarjeta contenedora para un gráfico o listado.
class ChartCard extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final Widget child;
  final String? error;

  const ChartCard({
    super.key,
    required this.titulo,
    this.subtitulo,
    required this.child,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            if (subtitulo != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  subtitulo!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (error != null)
              MensajeVacio(error!, icono: Icons.error_outline)
            else
              child,
          ],
        ),
      ),
    );
  }
}

/// Mensaje para cuando un reporte no tiene datos con los filtros elegidos.
class MensajeVacio extends StatelessWidget {
  final String texto;
  final IconData icono;

  const MensajeVacio(
    this.texto, {
    super.key,
    this.icono = Icons.insert_chart_outlined_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            Icon(icono, color: Colors.grey.shade400, size: 36),
            const SizedBox(height: 8),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
