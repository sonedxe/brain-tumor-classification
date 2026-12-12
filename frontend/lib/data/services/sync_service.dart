import 'dart:async';

import 'package:image_picker/image_picker.dart' show XFile;

import '../local/local_db.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'connectivity_service.dart';
import 'session_store.dart';

/// Sincroniza con el backend todo lo producido sin conexión.
///
/// Orden: cuentas pendientes -> feedback en cola -> predicciones pendientes.
/// Las predicciones se reenvían con su imagen original, de modo que el backend
/// vuelve a inferir y guarda el registro con su `id` real.
class SyncService {
  SyncService({
    required LocalDB db,
    ApiService? apiService,
    AuthService? authService,
    SessionStore? sessionStore,
  }) : _db = db,
       _apiService = apiService ?? ApiService(),
       _authService = authService ?? AuthService(),
       _sessionStore = sessionStore ?? SharedPreferencesSessionStore();

  final LocalDB _db;
  final ApiService _apiService;
  final AuthService _authService;
  final SessionStore _sessionStore;

  StreamSubscription<bool>? _subscription;
  Timer? _retryTimer;
  bool _running = false;

  /// Espera maxima del probe de salud al sincronizar. El servidor gratuito
  /// de Render duerme por inactividad: sin probe, cada intento podia colgar
  /// la cola hasta el timeout largo de clasificacion (60 s).
  static const Duration probeTimeout = Duration(seconds: 5);

  /// Reintento periodico en segundo plano mientras haya trabajo pendiente.
  static const Duration retryInterval = Duration(seconds: 30);

  /// Escucha la conectividad y sincroniza al reconectar; ademas reintenta
  /// periodicamente (con probe corto) para cuando el servidor despierta del
  /// arranque en frio, sin bloquear nunca la UI.
  void attach(ConnectivityService connectivity) {
    _subscription ??= connectivity.onlineChanges.listen((online) {
      if (online) {
        unawaited(syncNow());
      }
    });
    _retryTimer ??= Timer.periodic(retryInterval, (_) {
      unawaited(syncNow());
    });
  }

  Future<bool> _hasPendingWork() async {
    try {
      if ((await _db.readPending()).isNotEmpty) return true;
      if ((await _db.readFeedbackQueue()).isNotEmpty) return true;
      return (await _db.readAccounts()).any((a) => a.pendingSync);
    } catch (_) {
      return true; // Ante la duda, intentar sincronizar.
    }
  }

  Future<SyncResult> syncNow() async {
    if (_running || ConnectivityService.instance.isOffline) {
      return const SyncResult.empty();
    }
    // Sin cola pendiente no vale la pena ni despertar el servidor.
    if (!await _hasPendingWork()) {
      return const SyncResult.empty();
    }
    _running = true;
    var accounts = 0;
    var predictions = 0;
    var feedback = 0;
    try {
      // Server asleep (cold start): salir rapido y dejar la cola intacta;
      // el reintento periodico sincronizara cuando responda al probe.
      bool reachable;
      try {
        reachable = await _apiService.checkHealth(timeout: probeTimeout);
      } catch (_) {
        reachable = false;
      }
      if (!reachable) {
        return const SyncResult.empty();
      }
      await _restoreAuth();
      accounts = await _syncAccounts();
      feedback = await _syncFeedback();
      predictions = await _syncPredictions();
    } on Exception {
      // Un fallo de red deja la cola intacta para el siguiente intento.
    } finally {
      _running = false;
    }
    return SyncResult(
      accounts: accounts,
      predictions: predictions,
      feedback: feedback,
    );
  }

  /// Restaura el JWT persistido antes de sincronizar. Sin esto, la cola podía
  /// enviarse como anónima si el `AuthViewModel` aún no había restaurado la
  /// sesión al arrancar la app.
  Future<void> _restoreAuth() async {
    final token = await _sessionStore.readToken();
    ApiService.bearerToken =
        token != null && token.isNotEmpty && !token.startsWith('offline:')
        ? token
        : null;
  }

  Future<int> _syncAccounts() async {
    final pending = (await _db.readAccounts())
        .where((a) => a.pendingSync)
        .toList();
    var synced = 0;
    for (final account in pending) {
      try {
        final data = await _authService.register(
          account.name,
          account.email,
          account.password,
        );
        await _persistSession(
          data,
          account.name.isEmpty ? account.email : account.name,
        );
        await _db.saveAccount(account.copyWith(pendingSync: false));
        synced++;
      } on ApiException catch (error) {
        // La cuenta ya existe en el backend: se intenta iniciar sesión.
        if (error.statusCode == 400 || error.statusCode == 409) {
          try {
            final data = await _authService.login(
              account.email,
              account.password,
            );
            await _persistSession(
              data,
              account.name.isEmpty ? account.email : account.name,
            );
            await _db.saveAccount(account.copyWith(pendingSync: false));
            synced++;
          } on ApiException {
            // Credenciales distintas: se conserva para revisión manual.
          }
        }
      }
    }
    return synced;
  }

  Future<void> _persistSession(
    Map<String, dynamic> data,
    String fallbackName,
  ) async {
    final token = data['access_token'] as String?;
    if (token == null || token.isEmpty) {
      return;
    }
    await _sessionStore.save(
      token: token,
      name: (data['name'] as String?) ?? fallbackName,
    );
  }

  Future<int> _syncFeedback() async {
    final queue = await _db.readFeedbackQueue();
    final remaining = <QueuedFeedback>[];
    var synced = 0;
    for (var i = 0; i < queue.length; i++) {
      final item = queue[i];
      try {
        await _apiService.sendFeedback(
          predictionId: item.predictionId,
          isCorrect: item.isCorrect,
          correctedLabel: item.correctedLabel,
          comment: item.comment,
        );
        synced++;
      } on ApiException catch (error) {
        if (error.isNetwork) {
          // Se conserva este elemento y todos los posteriores para el
          // siguiente intento; los ya enviados no se reenvían.
          remaining.addAll(queue.sublist(i));
          break;
        }
        final status = error.statusCode;
        final permanent =
            status == 400 ||
            status == 404 ||
            status == 409 ||
            status == 413 ||
            status == 415 ||
            status == 422;
        if (!permanent) {
          // 401/403/5xx: el feedback sigue siendo válido; se reintenta luego.
          remaining.addAll(queue.sublist(i));
          break;
        }
      }
    }
    await _db.replaceFeedbackQueue(remaining);
    return synced;
  }

  Future<int> _syncPredictions() async {
    final pending = await _db.readPending();
    var synced = 0;
    for (final item in pending) {
      final bytes = await _db.readPendingImage(item.localId);
      if (bytes == null) {
        await _db.removePending(item.localId);
        continue;
      }
      try {
        await _apiService.predict(
          XFile.fromData(bytes, name: '${item.localId}.jpg'),
        );
        await _db.removePending(item.localId);
        synced++;
      } on ApiException catch (error) {
        if (error.isNetwork) {
          return synced;
        }
        final status = error.statusCode;
        final permanent =
            status == 400 ||
            status == 404 ||
            status == 413 ||
            status == 415 ||
            status == 422;
        if (permanent) {
          // La imagen o la peticion ya no son validas: se descarta para no
          // bloquear la cola. Un 401/403/5xx se conserva para reintentar.
          await _db.removePending(item.localId);
        } else {
          return synced;
        }
      }
    }
    return synced;
  }

  Future<void> dispose() async {
    _retryTimer?.cancel();
    await _subscription?.cancel();
    _apiService.dispose();
    _authService.dispose();
  }
}

class SyncResult {
  const SyncResult({
    required this.accounts,
    required this.predictions,
    required this.feedback,
  });

  const SyncResult.empty() : accounts = 0, predictions = 0, feedback = 0;

  final int accounts;
  final int predictions;
  final int feedback;

  bool get hasChanges => accounts + predictions + feedback > 0;
}
