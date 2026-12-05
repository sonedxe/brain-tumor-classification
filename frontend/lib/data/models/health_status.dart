/// Modelo de datos: corresponde a `GET /api/v1/health`.
///
/// MVVM: DTO puro. La vista solo presenta lo que el ViewModel expone; no
/// interpreta JSON ni conoce la URL del backend.
library;

class HealthStatus {
  const HealthStatus({
    required this.status,
    required this.service,
    required this.version,
    required this.modelReady,
    required this.modelVersion,
    required this.modelArchitecture,
    required this.classes,
    required this.database,
    required this.gitCommit,
    required this.gitBranch,
    required this.environment,
    required this.startedAt,
    required this.uptimeSeconds,
    required this.pythonVersion,
    required this.timestamp,
    this.builtAt,
    this.deployedAt,
  });

  final String status;
  final String service;
  final String version;
  final bool modelReady;
  final String modelVersion;
  final String modelArchitecture;
  final List<String> classes;
  final String database;
  final String gitCommit;
  final String gitBranch;
  final String environment;
  final DateTime? builtAt;
  final DateTime? deployedAt;
  final DateTime startedAt;
  final double uptimeSeconds;
  final String pythonVersion;
  final DateTime timestamp;

  bool get isHealthy =>
      status == 'ok' && modelReady && database != 'error';

  String get shortCommit =>
      gitCommit.length > 7 ? gitCommit.substring(0, 7) : gitCommit;

  String get environmentLabel => switch (environment) {
        'production' => 'Producción',
        'development' => 'Desarrollo',
        'test' => 'Pruebas',
        _ => environment,
      };

  String get uptimeLabel {
    final total = uptimeSeconds.round();
    if (total < 60) return '${total}s';
    final minutes = total ~/ 60;
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours < 24) return '${hours}h ${rest}m';
    final days = hours ~/ 24;
    return '${days}d ${hours % 24}h';
  }

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    final build = (json['build'] as Map?)?.cast<String, dynamic>() ?? const {};
    final rawClasses = (json['classes'] as List?) ?? const [];

    return HealthStatus(
      status: json['status'] as String? ?? 'unknown',
      service: json['service'] as String? ?? '',
      version: json['version'] as String? ??
          json['app_version'] as String? ??
          'sin reportar',
      modelReady: json['model_ready'] as bool? ?? false,
      modelVersion: json['model_version'] as String? ?? 'desconocida',
      modelArchitecture: json['model_architecture'] as String? ?? '—',
      classes: rawClasses.whereType<String>().toList(growable: false),
      database: json['database'] as String? ?? 'unknown',
      gitCommit: build['git_commit'] as String? ?? 'unknown',
      gitBranch: build['git_branch'] as String? ?? 'unknown',
      environment: build['environment'] as String? ?? 'desconocido',
      builtAt: DateTime.tryParse(build['built_at'] as String? ?? ''),
      deployedAt: DateTime.tryParse(build['deployed_at'] as String? ?? ''),
      startedAt: DateTime.tryParse(build['started_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      uptimeSeconds: (build['uptime_seconds'] as num?)?.toDouble() ?? 0,
      pythonVersion: build['python_version'] as String? ?? '—',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}
