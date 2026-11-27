import 'package:flutter/foundation.dart' show kIsWeb;

/// Configuración de conexión con la API Laravel.
///
/// - **Android por cable USB:** usa `127.0.0.1:8000`, que llega a la PC gracias
///   a `adb reverse tcp:8000 tcp:8000` (lo configura `iniciar_entorno.ps1`).
/// - **Versión web:** la sirve el mismo Laravel en `/app/`, así que usa el
///   mismo servidor desde el que se abrió la página (`iniciar_web.ps1`).
/// - **Otra dirección:** `flutter run --dart-define=API_URL=http://192.168.1.50:8000/api`
class ApiConfig {
  static const String _definida = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_definida.isNotEmpty) return _definida;
    if (kIsWeb) return '${Uri.base.origin}/api';
    return 'http://127.0.0.1:8000/api';
  }

  static const Duration timeout = Duration(seconds: 20);
}
