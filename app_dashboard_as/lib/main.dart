import 'package:flutter/material.dart';

import 'core/api_service.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Si el servidor rechaza el token (expiró o fue revocado) se vuelve al login
  ApiService.instance.onSesionExpirada = () {
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(
          mensaje: 'Tu sesión expiró. Vuelve a iniciar sesión.',
        ),
      ),
      (_) => false,
    );
  };

  runApp(const EdpDashboardApp());
}

class EdpDashboardApp extends StatelessWidget {
  const EdpDashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'EDP Dashboard',
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}

/// Decide la pantalla inicial: si hay un token guardado y sigue siendo
/// válido entra directo al panel; si no, muestra el login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _verificarSesion();
  }

  Future<void> _verificarSesion() async {
    final api = ApiService.instance;
    Widget destino = const LoginScreen();

    if (await api.tieneSesionGuardada()) {
      try {
        await api.perfil();
        destino = const HomeScreen();
      } on ApiException catch (e) {
        // Sin conexión: se conserva la sesión y se entra al panel, que
        // mostrará el error con opción de reintentar.
        if (!e.isUnauthorized && api.usuarioActual != null) {
          destino = const HomeScreen();
        }
      }
    }

    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => destino));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.analytics_rounded, size: 72, color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Escuela EDP',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 32),
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
