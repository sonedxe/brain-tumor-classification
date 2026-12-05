import '../models/health_status.dart';
import '../services/api_service.dart';

/// Repositorio de diagnostico del backend.
///
/// MVVM: aísla al ViewModel del transporte HTTP y permite inyectar un cliente
/// falso en las pruebas.
class HealthRepository {
  HealthRepository({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  final ApiService _apiService;

  Future<HealthStatus> fetchHealth() => _apiService.fetchHealth();

  void dispose() => _apiService.dispose();
}
