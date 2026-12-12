import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/health_status.dart';
import '../data/repositories/health_repository.dart';
import '../data/services/api_service.dart';

enum SystemStatusState { idle, loading, success, error }

/// ViewModel del estado de la plataforma (health + version desplegada).
///
/// Permite verificar desde la app que Render sirve la version y el commit
/// esperados, sin abrir el navegador ni usar herramientas externas.
class SystemStatusViewModel extends ChangeNotifier {
  SystemStatusViewModel({HealthRepository? repository})
    : _repository = repository ?? HealthRepository();

  final HealthRepository _repository;

  SystemStatusState _state = SystemStatusState.idle;
  HealthStatus? _health;
  String? _errorMessage;
  int? _latencyMs;
  DateTime? _lastCheckedAt;

  SystemStatusState get state => _state;
  HealthStatus? get health => _health;
  String? get errorMessage => _errorMessage;
  int? get latencyMs => _latencyMs;
  DateTime? get lastCheckedAt => _lastCheckedAt;
  bool get isLoading => _state == SystemStatusState.loading;
  bool get hasHealth => _health != null;

  Future<void> load() async {
    if (_state == SystemStatusState.loading) {
      return;
    }
    _state = SystemStatusState.loading;
    _errorMessage = null;
    notifyListeners();

    final stopwatch = Stopwatch()..start();
    try {
      // Timeout corto y honesto: si Render esta despertando, el diagnostico
      // lo dice en segundos en vez de girar hasta el timeout de 60 s. La app
      // sigue clasificando en local mientras tanto.
      _health = await _repository.fetchHealth().timeout(
        const Duration(seconds: 8),
      );
      stopwatch.stop();
      _latencyMs = stopwatch.elapsedMilliseconds;
      _lastCheckedAt = DateTime.now();
      _state = SystemStatusState.success;
    } on TimeoutException {
      stopwatch.stop();
      _errorMessage =
          'El servidor tarda en despertar (plan gratuito). Reintenta en unos '
          'segundos; mientras tanto la app clasifica con el modelo local.';
      _state = SystemStatusState.error;
    } on ApiException catch (error) {
      stopwatch.stop();
      _errorMessage = error.message;
      _state = SystemStatusState.error;
    } on Exception catch (error) {
      stopwatch.stop();
      _errorMessage = 'No se pudo consultar el estado: $error';
      _state = SystemStatusState.error;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }
}
