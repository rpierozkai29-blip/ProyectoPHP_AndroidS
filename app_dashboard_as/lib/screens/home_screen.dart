import 'package:flutter/material.dart';

import '../core/api_service.dart';
import '../models/filtros.dart';
import '../modules/modulos.dart';
import '../theme/app_theme.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/report_page.dart';
import 'login_screen.dart';

/// Pantalla principal: menú lateral de módulos + filtros globales.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _actual = 0;
  int _recarga = 0;
  Filtros _filtros = Filtros.vacio;

  ModuloReporte get _modulo => modulos[_actual];

  Future<void> _abrirFiltros() async {
    final nuevos = await mostrarPanelFiltros(context, _filtros);
    if (nuevos != null && mounted) setState(() => _filtros = nuevos);
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Deseas salir del panel de reportes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Salir',
              style: TextStyle(color: AppTheme.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    await ApiService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_modulo.titulo),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () => setState(() => _recarga++),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Filtros',
            onPressed: _abrirFiltros,
            icon: Badge(
              isLabelVisible: _filtros.activos,
              label: Text('${_filtros.cantidad}'),
              backgroundColor: AppTheme.primary,
              child: const Icon(Icons.filter_list_rounded),
            ),
          ),
        ],
      ),
      drawer: _Menu(
        actual: _actual,
        onSeleccionar: (i) {
          setState(() => _actual = i);
          Navigator.pop(context);
        },
        onCerrarSesion: _cerrarSesion,
      ),
      body: Column(
        children: [
          if (_filtros.activos)
            _ChipsFiltros(
              filtros: _filtros,
              onLimpiar: () => setState(() => _filtros = Filtros.vacio),
              onEditar: _abrirFiltros,
            ),
          Expanded(
            child: ReportPage(
              key: ValueKey('$_actual-$_recarga'),
              modulo: _modulo,
              filtros: _filtros,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipsFiltros extends StatelessWidget {
  final Filtros filtros;
  final VoidCallback onLimpiar;
  final VoidCallback onEditar;

  const _ChipsFiltros({
    required this.filtros,
    required this.onLimpiar,
    required this.onEditar,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          for (final e in filtros.etiquetas)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                avatar: const Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: AppTheme.primary,
                ),
                label: Text(e, style: const TextStyle(fontSize: 12)),
                onPressed: onEditar,
                backgroundColor: AppTheme.primary.withValues(alpha: 0.08),
                side: BorderSide.none,
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.close_rounded, size: 16),
            label: const Text('Limpiar', style: TextStyle(fontSize: 12)),
            onPressed: onLimpiar,
            side: BorderSide(color: Colors.grey.shade300),
          ),
        ],
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  final int actual;
  final ValueChanged<int> onSeleccionar;
  final VoidCallback onCerrarSesion;

  const _Menu({
    required this.actual,
    required this.onSeleccionar,
    required this.onCerrarSesion,
  });

  @override
  Widget build(BuildContext context) {
    final usuario = ApiService.instance.usuarioActual;

    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 24,
              bottom: 24,
              left: 20,
              right: 20,
            ),
            color: AppTheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.analytics_rounded,
                    size: 30,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'BI - Escuela EDP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (usuario != null)
                  Text(
                    '${usuario.nombre} · ${usuario.rol}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  )
                else
                  const Text(
                    'Panel analítico',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: modulos.length,
              itemBuilder: (_, i) {
                final m = modulos[i];
                final sel = i == actual;
                return Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: sel
                        ? AppTheme.primary.withValues(alpha: 0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: Icon(
                      m.icono,
                      color: sel ? AppTheme.primary : AppTheme.textMuted,
                    ),
                    title: Text(
                      m.menu,
                      style: TextStyle(
                        color: sel ? AppTheme.primary : AppTheme.textDark,
                        fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      m.descripcion,
                      style: const TextStyle(fontSize: 11),
                    ),
                    onTap: () => onSeleccionar(i),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppTheme.danger),
              title: const Text(
                'Cerrar sesión',
                style: TextStyle(
                  color: AppTheme.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: onCerrarSesion,
            ),
          ),
        ],
      ),
    );
  }
}
