import 'package:flutter/material.dart';

import '../core/api_service.dart';
import '../models/filtros.dart';
import '../theme/app_theme.dart';

/// Resultados de los endpoints de un módulo, indexados por clave.
class ReportData {
  final Map<String, dynamic> _datos;
  final Map<String, String> _errores;

  const ReportData(this._datos, this._errores);

  List<Map<String, dynamic>> lista(String clave) {
    final v = _datos[clave];
    if (v is List) {
      return v
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Map<String, dynamic> mapa(String clave) {
    final v = _datos[clave];
    return v is Map ? Map<String, dynamic>.from(v) : const {};
  }

  String? error(String clave) => _errores[clave];
}

/// Definición declarativa de un módulo de reportes.
class ModuloReporte {
  final String titulo;
  final String menu;
  final String descripcion;
  final IconData icono;

  /// clave -> ruta del endpoint (relativa a /api)
  final Map<String, String> endpoints;

  /// Construye las secciones del reporte a partir de los datos cargados.
  final List<Widget> Function(BuildContext context, ReportData data) builder;

  const ModuloReporte({
    required this.titulo,
    required this.menu,
    required this.descripcion,
    required this.icono,
    required this.endpoints,
    required this.builder,
  });
}

/// Página genérica: carga en paralelo los endpoints del módulo, maneja
/// estados de carga/error y recarga al cambiar filtros o al deslizar.
class ReportPage extends StatefulWidget {
  final ModuloReporte modulo;
  final Filtros filtros;

  const ReportPage({super.key, required this.modulo, required this.filtros});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  ReportData? _data;
  String? _errorGeneral;
  bool _cargando = true;
  int _solicitud = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(covariant ReportPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filtros != widget.filtros ||
        oldWidget.modulo.titulo != widget.modulo.titulo) {
      _cargar();
    }
  }

  Future<void> _cargar() async {
    final id = ++_solicitud;
    setState(() {
      _cargando = true;
      _errorGeneral = null;
    });

    final api = ApiService.instance;
    final claves = widget.modulo.endpoints.keys.toList();
    final datos = <String, dynamic>{};
    final errores = <String, String>{};

    await Future.wait(
      claves.map((clave) async {
        try {
          datos[clave] = await api.get(
            widget.modulo.endpoints[clave]!,
            query: widget.filtros.query,
          );
        } on ApiException catch (e) {
          errores[clave] = e.message;
        } catch (e) {
          errores[clave] = 'Respuesta inesperada del servidor.';
        }
      }),
    );

    // Ignora respuestas de solicitudes antiguas (el usuario cambió filtros)
    if (!mounted || id != _solicitud) return;

    setState(() {
      _cargando = false;
      if (errores.length == claves.length) {
        _errorGeneral = errores.values.first;
        _data = null;
      } else {
        _data = ReportData(datos, errores);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando && _data == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_errorGeneral != null) {
      return _EstadoError(mensaje: _errorGeneral!, onReintentar: _cargar);
    }

    final secciones = widget.modulo.builder(context, _data!);

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _cargar,
          color: AppTheme.primary,
          // En pantallas grandes (navegador / proyector) el contenido se
          // centra con un ancho máximo para que los gráficos no se estiren.
          child: LayoutBuilder(
            builder: (context, constraints) {
              const anchoMaximo = 1100.0;
              final lateral = constraints.maxWidth > anchoMaximo + 32
                  ? (constraints.maxWidth - anchoMaximo) / 2
                  : 16.0;
              return ListView.separated(
                padding: EdgeInsets.fromLTRB(lateral, 8, lateral, 32),
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: secciones.length,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (_, i) => secciones[i],
              );
            },
          ),
        ),
        if (_cargando)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              minHeight: 3,
              color: AppTheme.primary,
            ),
          ),
      ],
    );
  }
}

class _EstadoError extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;

  const _EstadoError({required this.mensaje, required this.onReintentar});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 64,
              color: AppTheme.textMuted,
            ),
            const SizedBox(height: 16),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textDark, fontSize: 15),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 200,
              child: ElevatedButton.icon(
                onPressed: onReintentar,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
