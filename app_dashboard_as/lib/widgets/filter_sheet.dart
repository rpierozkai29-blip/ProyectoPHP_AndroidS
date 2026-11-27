import 'package:flutter/material.dart';

import '../core/api_service.dart';
import '../models/filtros.dart';
import '../theme/app_theme.dart';

/// Catálogos de filtros (se cargan una sola vez por sesión).
List<Map<String, dynamic>>? _periodosCache;
List<Map<String, dynamic>>? _categoriasCache;

int? _id(dynamic v) => v == null ? null : int.tryParse('$v');

List<Map<String, dynamic>> _lista(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : [];

/// Abre el panel de filtros y devuelve los filtros elegidos (o null si se cancela).
Future<Filtros?> mostrarPanelFiltros(BuildContext context, Filtros actuales) {
  return showModalBottomSheet<Filtros>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
    ),
    builder: (_) => _PanelFiltros(actuales: actuales),
  );
}

class _PanelFiltros extends StatefulWidget {
  final Filtros actuales;

  const _PanelFiltros({required this.actuales});

  @override
  State<_PanelFiltros> createState() => _PanelFiltrosState();
}

class _PanelFiltrosState extends State<_PanelFiltros> {
  late int? _periodo = widget.actuales.periodoId;
  late int? _categoria = widget.actuales.categoriaId;
  late int? _evento = widget.actuales.eventoId;

  List<Map<String, dynamic>> _periodos = _periodosCache ?? [];
  List<Map<String, dynamic>> _categorias = _categoriasCache ?? [];
  List<Map<String, dynamic>> _eventos = [];

  bool _cargandoBase = _periodosCache == null;
  bool _cargandoEventos = false;
  String? _error;
  int _solicitudEventos = 0;

  @override
  void initState() {
    super.initState();
    _cargarBase();
    _cargarEventos(mantenerEvento: true);
  }

  Future<void> _cargarBase() async {
    if (_periodosCache != null) return;
    try {
      final data = await ApiService.instance.get('/reportes/filtros/base');
      _periodosCache = _lista(data['periodos']);
      _categoriasCache = _lista(data['categorias']);
      if (!mounted) return;
      setState(() {
        _periodos = _periodosCache!;
        _categorias = _categoriasCache!;
        _cargandoBase = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _cargandoBase = false;
        });
      }
    }
  }

  Future<void> _cargarEventos({bool mantenerEvento = false}) async {
    final id = ++_solicitudEventos;
    setState(() {
      _cargandoEventos = true;
      if (!mantenerEvento) _evento = null;
    });
    try {
      final data = await ApiService.instance.get(
        '/reportes/filtros/eventos',
        query: {'periodo_id': _periodo, 'categoria_id': _categoria},
      );
      if (!mounted || id != _solicitudEventos) return;
      setState(() {
        _eventos = _lista(data);
        if (!_eventos.any((e) => _id(e['id']) == _evento)) _evento = null;
        _cargandoEventos = false;
      });
    } on ApiException catch (e) {
      if (mounted && id == _solicitudEventos) {
        setState(() {
          _error = e.message;
          _cargandoEventos = false;
        });
      }
    }
  }

  String? _nombre(List<Map<String, dynamic>> lista, int? id, String campo) {
    if (id == null) return null;
    for (final e in lista) {
      if (_id(e['id']) == id) return '${e[campo]}';
    }
    return null;
  }

  void _aplicar() {
    Navigator.pop(
      context,
      Filtros(
        periodoId: _periodo,
        periodoNombre: _nombre(_periodos, _periodo, 'nombre'),
        categoriaId: _categoria,
        categoriaNombre: _nombre(_categorias, _categoria, 'nombre'),
        eventoId: _evento,
        eventoNombre: _nombre(_eventos, _evento, 'nombre_evento'),
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String todos,
    required int? valor,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) texto,
    required ValueChanged<int?> onChanged,
  }) {
    return DropdownButtonFormField<int?>(
      // La key fuerza a reconstruir el campo cuando cambian las opciones
      key: ValueKey('$label-$valor-${items.length}'),
      initialValue: valor,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem<int?>(value: null, child: Text(todos)),
        for (final e in items)
          DropdownMenuItem<int?>(
            value: _id(e['id']),
            child: Text(texto(e), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 24,
        right: 24,
        top: 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filtros analíticos',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Text(
              'Se aplican a todos los módulos.',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppTheme.danger),
                ),
              ),
            if (_cargandoBase)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.primary),
                ),
              )
            else ...[
              _dropdown(
                label: 'Periodo académico',
                todos: 'Todos los periodos',
                valor: _periodo,
                items: _periodos,
                texto: (p) =>
                    '${p['nombre']}${p['estado'] == 'ACTIVO' ? '  •  activo' : ''}',
                onChanged: (v) {
                  setState(() => _periodo = v);
                  _cargarEventos();
                },
              ),
              const SizedBox(height: 16),
              _dropdown(
                label: 'Categoría',
                todos: 'Todas las categorías',
                valor: _categoria,
                items: _categorias,
                texto: (c) => '${c['nombre']}',
                onChanged: (v) {
                  setState(() => _categoria = v);
                  _cargarEventos();
                },
              ),
              const SizedBox(height: 16),
              if (_cargandoEventos)
                const SizedBox(
                  height: 56,
                  child: Center(
                    child: LinearProgressIndicator(color: AppTheme.primary),
                  ),
                )
              else
                _dropdown(
                  label: 'Evento / curso específico',
                  todos: 'Todos los eventos (${_eventos.length})',
                  valor: _evento,
                  items: _eventos,
                  texto: (e) {
                    final f = '${e['fecha_evento'] ?? ''}';
                    return f.length >= 10
                        ? '${e['nombre_evento']} · ${f.substring(8, 10)}/${f.substring(5, 7)}'
                        : '${e['nombre_evento']}';
                  },
                  onChanged: (v) => setState(() => _evento = v),
                ),
            ],
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, Filtros.vacio),
                    child: const Text('Limpiar'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _cargandoBase ? null : _aplicar,
                    child: const Text('Aplicar'),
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
