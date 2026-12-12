/// Configuracion de la capa de presentacion.
///
/// MVVM: aqui viven valores de entorno, nunca logica de negocio ni llamadas
/// HTTP. Las vistas y los ViewModel no deben conocer la URL del backend.
library;

class AppConfig {
  const AppConfig._();

  /// Base de la API v1.
  ///
  /// 10.0.2.2 es el alias que el emulador de Android usa para alcanzar el
  /// host. En el simulador de iOS es `localhost`, y en un dispositivo fisico
  /// la IP local de la maquina, por lo que se inyecta en tiempo de ejecucion:
  ///
  /// ```
  /// flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
  /// ```
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  /// El plan free de Render tarda ~20 s en la primera inferencia (0.1 CPU),
  /// por lo que el timeout debe cubrir el cold start y la primera pasada.
  static const Duration requestTimeout = Duration(seconds: 60);

  /// Espera maxima al comprobar si el servidor responde (probe de salud).
  ///
  /// Render free duerme por inactividad (~30 s de arranque): la app no debe
  /// colgarse ese tiempo en cada clasificacion. Si el probe no responde en
  /// este plazo, se asume "despertando" y se clasifica con el modelo local,
  /// sincronizando despues en segundo plano.
  static const Duration serverProbeTimeout = Duration(seconds: 4);
  static const int maxImageBytes = 10 * 1024 * 1024;
  static const String appTitle = 'Clasificación de tumores cerebrales';

  /// Version visible en la app. Se inyecta en build para que coincida con
  /// `pubspec.yaml` y con el backend; el valor por defecto evita mostrar
  /// "desconocida" en un `flutter run` rapido.
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.2.0',
  );
  static const String appBuild = String.fromEnvironment(
    'APP_BUILD',
    defaultValue: '3',
  );
}
