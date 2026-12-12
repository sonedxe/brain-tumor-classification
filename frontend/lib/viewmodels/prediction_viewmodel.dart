import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../core/config.dart';
import '../data/models/prediction_model.dart';
import '../data/repositories/prediction_repository.dart';
import '../data/services/api_service.dart';
import '../data/services/connectivity_service.dart';
import '../data/services/notification_service.dart';
import '../data/services/offline_service.dart';

enum PredictionStatus { idle, loading, success, error }

/// ViewModel de MVVM: mantiene el estado y las reglas, sin saber de widgets.
///
/// Las vistas observan este objeto con `Consumer` o `context.watch` y se
/// redibujan. Ninguna vista hace HTTP ni decide que hacer tras un error.
/// Trabaja con `XFile` para ser compatible con movil y web.
///
/// Si no hay conexión (o el backend no responde), clasifica con el modelo
/// ONNX local y deja la predicción en cola para sincronizarla.
class PredictionViewModel extends ChangeNotifier {
  PredictionViewModel({
    PredictionRepository? repository,
    OfflineService? offlineService,
    ConnectivityService? connectivity,
    NotificationService? notifications,
    Duration serverProbeTimeout = AppConfig.serverProbeTimeout,
  }) : _repository = repository ?? PredictionRepository(),
       _offlineService = offlineService,
       _notifications = notifications,
       _serverProbeTimeout = serverProbeTimeout,
       _connectivity = connectivity ?? ConnectivityService.instance {
    _connectivity.addListener(notifyListeners);
  }

  final PredictionRepository _repository;
  final OfflineService? _offlineService;
  final NotificationService? _notifications;
  final ConnectivityService _connectivity;
  final Duration _serverProbeTimeout;
  final ImagePicker _picker = ImagePicker();

  PredictionStatus _status = PredictionStatus.idle;
  PredictionModel? _prediction;
  XFile? _selectedImage;
  String? _errorMessage;
  String? _statusMessage;
  bool _serverWaking = false;
  bool _usedOffline = false;
  int _requestToken = 0;

  PredictionStatus get status => _status;
  PredictionModel? get prediction => _prediction;
  XFile? get selectedImage => _selectedImage;
  String? get errorMessage => _errorMessage;

  /// Mensaje honesto del paso actual (probe, servidor despertando, local…).
  String? get statusMessage => _statusMessage;

  /// true mientras se comprueba si el servidor responde (arranque en frio).
  bool get isServerWaking => _serverWaking;
  bool get isBusy => _status == PredictionStatus.loading;
  bool get hasResult => _status == PredictionStatus.success;
  bool get isOffline => _connectivity.isOffline;
  bool get usedOffline => _usedOffline;
  bool get canClassify =>
      _selectedImage != null && _status != PredictionStatus.loading;

  Uri? get gradcamUrl {
    final path = _prediction?.gradcamPath;
    if (path == null || path.isEmpty) {
      return null;
    }
    return _repository.resolveStaticPath(path);
  }

  void selectImage(XFile file) {
    _requestToken++;
    _selectedImage = file;
    _prediction = null;
    _errorMessage = null;
    _statusMessage = null;
    _serverWaking = false;
    _usedOffline = false;
    _status = PredictionStatus.idle;
    notifyListeners();
  }

  Future<void> pickFromGallery() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked == null) {
        return;
      }
      selectImage(picked);
    } on Exception catch (error) {
      _fail('No se pudo abrir la galeria: $error');
    }
  }

  Future<void> pickFromCamera() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked == null) {
        return;
      }
      selectImage(picked);
    } on Exception catch (error) {
      _fail('No se pudo usar la camara: $error');
    }
  }

  Future<void> classify() async {
    final image = _selectedImage;
    if (image == null) {
      _fail('Selecciona una imagen primero');
      return;
    }

    final token = ++_requestToken;
    _status = PredictionStatus.loading;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();

    if (_connectivity.isOffline) {
      await _classifyOffline(image, token);
      return;
    }

    // Arranque en frio de Render: probe corto de salud. Si no responde en
    // unos segundos NO se espera el timeout largo de la clasificacion: se
    // clasifica con el modelo local y la cola se sincroniza sola cuando el
    // servidor despierte (SyncService reintenta en segundo plano). El probe
    // igual despierta el servicio; solo no bloqueamos la UI esperandolo.
    _serverWaking = true;
    _statusMessage = 'Comprobando el servidor…';
    notifyListeners();
    bool reachable;
    try {
      reachable = await _repository.isBackendReachable(
        timeout: _serverProbeTimeout,
      );
    } catch (_) {
      reachable = false;
    }
    if (token != _requestToken) {
      return;
    }
    if (!reachable && _offlineService != null) {
      _statusMessage =
          'El servidor tarda en despertar: usando el modelo local. '
          'Se sincronizará solo cuando responda.';
      notifyListeners();
      await _classifyOffline(image, token);
      return;
    }
    _serverWaking = false;
    _statusMessage = 'Servidor listo: analizando en línea (con Grad-CAM)…';
    notifyListeners();

    try {
      final prediction = await _repository.classify(image);
      if (token != _requestToken) {
        return;
      }
      _prediction = prediction;
      _usedOffline = false;
      _statusMessage = null;
      _status = PredictionStatus.success;
      _notifyCompleted();
    } on ApiException catch (error) {
      if (token != _requestToken) {
        return;
      }
      final serverUnavailable =
          error.statusCode != null && error.statusCode! >= 500;
      if ((error.isNetwork || serverUnavailable) && _offlineService != null) {
        await _classifyOffline(image, token);
        return;
      }
      _fail(error.message);
    } on Exception catch (error) {
      if (token != _requestToken) {
        return;
      }
      _fail('Ocurrio un error inesperado: $error');
    }
    if (token == _requestToken) {
      notifyListeners();
    }
  }

  Future<void> _classifyOffline(XFile image, int token) async {
    if (token != _requestToken) {
      return;
    }
    if (_offlineService == null) {
      _fail('El modo sin conexión no está disponible en este dispositivo.');
      return;
    }
    try {
      final prediction = await _offlineService.classify(image);
      if (token != _requestToken) {
        return;
      }
      _prediction = prediction;
      _usedOffline = true;
      _statusMessage = null;
      _serverWaking = false;
      _status = PredictionStatus.success;
      _notifyCompleted();
    } on OfflineException catch (error) {
      if (token != _requestToken) {
        return;
      }
      _fail(error.message);
    } on UnsupportedError catch (error) {
      if (token != _requestToken) {
        return;
      }
      _fail(error.message ?? 'Inferencia offline no soportada');
    } on Exception catch (error) {
      if (token != _requestToken) {
        return;
      }
      _fail('No se pudo clasificar sin conexión: $error');
    }
    if (token == _requestToken) {
      notifyListeners();
    }
  }

  /// Dispara la notificacion local de analisis completado (sin esperar).
  void _notifyCompleted() {
    final prediction = _prediction;
    if (prediction != null) {
      _notifications?.showAnalysisComplete(prediction);
    }
  }

  void clear() {
    _requestToken++;
    _status = PredictionStatus.idle;
    _prediction = null;
    _selectedImage = null;
    _errorMessage = null;
    _statusMessage = null;
    _serverWaking = false;
    _usedOffline = false;
    notifyListeners();
  }

  void _fail(String message) {
    _errorMessage = message;
    _statusMessage = null;
    _serverWaking = false;
    _status = PredictionStatus.error;
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivity.removeListener(notifyListeners);
    _repository.dispose();
    _offlineService?.dispose();
    super.dispose();
  }
}
