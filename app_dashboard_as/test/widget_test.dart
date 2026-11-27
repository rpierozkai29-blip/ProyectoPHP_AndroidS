import 'dart:convert';

import 'package:app_dashboard_as/core/api_service.dart';
import 'package:app_dashboard_as/core/formatters.dart';
import 'package:app_dashboard_as/models/filtros.dart';
import 'package:app_dashboard_as/modules/modulos.dart';
import 'package:app_dashboard_as/screens/login_screen.dart';
import 'package:app_dashboard_as/theme/app_theme.dart';
import 'package:app_dashboard_as/widgets/report_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Respuestas simuladas de la API para todos los endpoints de reportes.
final Map<String, Object> _respuestas = {
  '/reportes/resumen/kpis': {
    'contexto': 'Total histórico',
    'ingresos': 1332941.22,
    'operaciones_pago': 4717,
    'nro_ventas': 3619,
    'monto_vendido': 1432885.65,
    'ticket_promedio': 395.93,
    'saldo_pendiente': 96389.43,
    'alumnos_inscritos': 4132,
    'alumnos_nuevos': 3491,
    'eventos_abiertos': 79,
    'ocupacion_promedio': 72.4,
  },
  '/reportes/cobranzas/kpis': {
    'saldo_pendiente': 96389.43,
    'ventas_con_deuda': 304,
    'tasa_cobranza': 93.3,
    'cuotas_vencidas': 95,
    'monto_cuotas_vencidas': 40000,
    'cuotas_por_vencer': 5,
    'monto_cuotas_por_vencer': 2000,
    'pagos_por_validar': 6,
    'monto_pagos_por_validar': 625,
    'pagos_anulados': 56,
    'monto_pagos_anulados': 15324.82,
  },
};

final _serie = [
  {
    'etiqueta': 'Ene 26',
    'valor': 1200.5,
    'total': 300,
    'ventas': 3,
    'inscritos': 5,
    'aforo': 10,
    'compras': 2,
    'ticket_promedio': 100,
    'cobrado': 50,
    'pendiente': 20,
    'activo': true,
    'cuota': 1,
    'vencimiento': '2026-01-10',
    'vencida': true,
    'celular': '999',
    'desde': '2026-01-01',
  },
  {
    'etiqueta': 'Feb 26',
    'valor': 900,
    'total': 200,
    'ventas': 2,
    'inscritos': 3,
    'aforo': 10,
    'compras': 1,
    'ticket_promedio': 90,
    'cobrado': 40,
    'pendiente': 0,
    'activo': false,
    'cuota': 2,
    'vencimiento': '2026-12-10',
    'vencida': false,
    'celular': '',
    'desde': null,
  },
];

MockClient _mockApi({int status = 200}) => MockClient((req) async {
  if (status != 200) return http.Response(jsonEncode({'message': 'x'}), status);
  final path = req.url.path.replaceFirst('/api', '');
  final body = _respuestas[path] ?? _serie;
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
});

Widget _envolver(Widget child) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: Scaffold(body: child),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'auth_token': 'token-prueba'});
    await ApiService.instance.borrarSesionLocal();
    SharedPreferences.setMockInitialValues({'auth_token': 'token-prueba'});
  });

  group('Fmt', () {
    test('formatea soles y enteros con separador de miles', () {
      expect(Fmt.soles(1332941.2), 'S/ 1,332,941.20');
      expect(Fmt.soles('95'), 'S/ 95.00');
      expect(Fmt.entero(3491), '3,491');
      expect(Fmt.entero(-1200), '-1,200');
      expect(Fmt.compacto(1332941), '1.3M');
      expect(Fmt.compacto(45200), '45k');
      expect(Fmt.porcentaje(72.44), '72.4%');
      expect(Fmt.fecha('2026-10-07 00:00:00'), '07/10/2026');
      expect(Fmt.nombre('  Juan   Pérez '), 'Juan Pérez');
    });
  });

  group('Filtros', () {
    test('solo envía parámetros activos y compara por ids', () {
      const f = Filtros(periodoId: 8, periodoNombre: 'Agosto', eventoId: 3);
      expect(f.cantidad, 2);
      expect(f.query['categoria_id'], isNull);
      expect(f, const Filtros(periodoId: 8, eventoId: 3));
      expect(Filtros.vacio.activos, isFalse);
    });
  });

  testWidgets('login muestra validaciones de campos vacíos', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()),
    );
    await tester.tap(find.text('INGRESAR'));
    await tester.pump();
    expect(find.text('Ingresa tu usuario'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña'), findsOneWidget);
  });

  // Teléfono (360 dp de ancho) y navegador/proyector (1366 x 768)
  const pantallas = {
    'teléfono': (Size(1080, 2400), 3.0),
    'proyector': (Size(1366, 768), 1.0),
  };

  for (final modulo in modulos) {
    for (final p in pantallas.entries) {
      testWidgets('módulo "${modulo.menu}" se renderiza en ${p.key}', (
        tester,
      ) async {
        tester.view.physicalSize = p.value.$1;
        tester.view.devicePixelRatio = p.value.$2;
        addTearDown(tester.view.reset);

        ApiService.instance.client = _mockApi();
        await tester.pumpWidget(
          _envolver(ReportPage(modulo: modulo, filtros: Filtros.vacio)),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(Card), findsWidgets);

        // Recorre todo el listado para construir todas las secciones
        await tester.drag(find.byType(ListView).first, const Offset(0, -6000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('muestra error y botón reintentar si el servidor falla', (
    tester,
  ) async {
    ApiService.instance.client = _mockApi(status: 500);
    await tester.pumpWidget(
      _envolver(ReportPage(modulo: resumen, filtros: Filtros.vacio)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('un 401 cierra la sesión y avisa a la app', (tester) async {
    var expirada = false;
    ApiService.instance.onSesionExpirada = () => expirada = true;
    ApiService.instance.client = _mockApi(status: 401);
    await tester.pumpWidget(
      _envolver(ReportPage(modulo: ventas, filtros: Filtros.vacio)),
    );
    await tester.pumpAndSettle();
    expect(expirada, isTrue);
    expect(await ApiService.instance.tieneSesionGuardada(), isFalse);
  });
}
