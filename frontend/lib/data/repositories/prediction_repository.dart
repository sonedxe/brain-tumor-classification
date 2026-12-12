import 'package:image_picker/image_picker.dart' show XFile;

import '../models/prediction_model.dart';
import '../services/api_service.dart';

/// Repositorio: unica pieza que conoce a la vez el modelo y el servicio.
///
/// MVVM: el ViewModel depende de esta abstraccion y nunca de `ApiService`
/// directamente, lo que permite sustituirlo por un fake en las pruebas.
class PredictionRepository {
  PredictionRepository({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  final ApiService _apiService;

  String get baseUrl => _apiService.baseUrl;

  Future<PredictionModel> classify(XFile image) => _apiService.predict(image);

  Future<bool> isBackendReachable({Duration? timeout}) =>
      _apiService.checkHealth(timeout: timeout);

  Uri resolveStaticPath(String path) => _apiService.resolveStaticPath(path);

  void dispose() => _apiService.dispose();
}
