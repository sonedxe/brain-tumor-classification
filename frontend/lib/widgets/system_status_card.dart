import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/config.dart';
import '../core/formatting.dart';
import '../core/theme.dart';
import '../viewmodels/system_status_viewmodel.dart';

/// Tarjeta de diagnostico: verifica que la app, la API y el modelo coinciden.
///
/// Es la evidencia visible de que el despliegue de Render sirve la version
/// esperada; tambien funciona como herramienta de soporte en la demo final.
class SystemStatusCard extends StatelessWidget {
  const SystemStatusCard({super.key, required this.viewModel});

  final SystemStatusViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final health = viewModel.health;
        final isLoading = viewModel.isLoading;
        final hasError = viewModel.state == SystemStatusState.error;

        final statusColor = hasError
            ? AppTheme.error
            : health == null
                ? AppTheme.muted
                : health.isHealthy
                    ? AppTheme.success
                    : AppTheme.warning;
        final statusLabel = hasError
            ? 'Sin conexión'
            : health == null
                ? 'Sin verificar'
                : health.isHealthy
                    ? 'Operativo'
                    : 'Degradado';

        return Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryDark,
                      Color.lerp(AppTheme.primary, AppTheme.accent, 0.22)!,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Icon(
                        Icons.monitor_heart_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estado de la plataforma',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          Text(
                            'App, API y modelo desplegado en Render',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLoading)
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          else
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          const SizedBox(width: AppSpacing.xs + 2),
                          Text(
                            isLoading ? 'Verificando' : statusLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasError && health == null)
                      _ErrorBody(
                        message: viewModel.errorMessage ??
                            'No se pudo consultar el estado.',
                        onRetry: isLoading ? null : viewModel.load,
                      )
                    else ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            health == null || health.version == 'sin reportar'
                                ? 'API s/versión'
                                : 'v${health.version}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              'app ${AppConfig.appVersion}+${AppConfig.appBuild}',
                              style: const TextStyle(
                                color: AppTheme.muted,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (health != null) ...[
                        _StatusRow(
                          icon: Icons.tag,
                          label: 'Commit',
                          value: health.gitCommit == 'unknown'
                              ? 'No reportado'
                              : '${health.shortCommit} · ${health.gitBranch}',
                        ),
                        _StatusRow(
                          icon: Icons.public,
                          label: 'Entorno',
                          value: health.environment == 'desconocido'
                              ? 'No reportado'
                              : health.environmentLabel,
                        ),
                        _StatusRow(
                          icon: Icons.memory_outlined,
                          label: 'Modelo',
                          value:
                              '${health.modelArchitecture} · ${health.modelVersion}',
                        ),
                        _StatusRow(
                          icon: Icons.storage_outlined,
                          label: 'Base de datos',
                          value: switch (health.database) {
                            'ok' => 'Conectada',
                            'unknown' => 'No reportada',
                            _ => 'Error',
                          },
                          valueColor: switch (health.database) {
                            'ok' => AppTheme.success,
                            'unknown' => AppTheme.muted,
                            _ => AppTheme.error,
                          },
                        ),
                        _StatusRow(
                          icon: Icons.timer_outlined,
                          label: 'Encendido',
                          value: viewModel.latencyMs == null
                              ? health.uptimeLabel
                              : '${health.uptimeLabel} · ${viewModel.latencyMs} ms',
                        ),
                        if (health.startedAt.millisecondsSinceEpoch > 0)
                          _StatusRow(
                            icon: Icons.schedule,
                            label: 'Arranque',
                            value: formatTimestamp(
                              health.startedAt.toIso8601String(),
                            ),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              viewModel.lastCheckedAt == null
                                  ? 'Aún no se ha verificado'
                                  : 'Verificado ${formatTimestamp(viewModel.lastCheckedAt!.toIso8601String())}',
                              style: const TextStyle(
                                color: AppTheme.muted,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copiar diagnóstico',
                            visualDensity: VisualDensity.compact,
                            onPressed: health == null
                                ? null
                                : () => _copyDiagnostic(context, health),
                            icon: const Icon(Icons.copy_outlined, size: 19),
                          ),
                          TextButton.icon(
                            onPressed: isLoading ? null : viewModel.load,
                            icon: isLoading
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh, size: 18),
                            label: const Text('Verificar'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _copyDiagnostic(BuildContext context, health) async {
    final text = [
      'Brain Tumor Classification · diagnóstico',
      'App: ${AppConfig.appVersion}+${AppConfig.appBuild}',
      'API: ${health.version} (${health.gitCommit} · ${health.gitBranch})',
      'Entorno: ${health.environmentLabel}',
      'Modelo: ${health.modelArchitecture} · ${health.modelVersion}',
      'Modelo listo: ${health.modelReady}',
      'Base de datos: ${health.database}',
      'Uptime: ${health.uptimeLabel}',
      'Latencia: ${viewModel.latencyMs ?? '—'} ms',
      'Timestamp: ${health.timestamp.toIso8601String()}',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Diagnóstico copiado al portapapeles')),
      );
    }
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 1),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.muted),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppTheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppTheme.errorSoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.cloud_off_outlined,
                  size: 18, color: AppTheme.error),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppTheme.error,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ),
      ],
    );
  }
}
