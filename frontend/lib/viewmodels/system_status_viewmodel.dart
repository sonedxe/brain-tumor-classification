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
      _health = await _repository.fetchHealth();
      stopwatch.stop();
      _latencyMs = stopwatch.elapsedMilliseconds;
      _lastCheckedAt = DateTime.now();
      _state = SystemStatusState.success;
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
