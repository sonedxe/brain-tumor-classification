import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/services/connectivity_service.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/history_viewmodel.dart';
import '../viewmodels/stats_viewmodel.dart';
import '../viewmodels/system_status_viewmodel.dart';
import 'auth_view.dart';
import 'history_view.dart';
import 'home_view.dart';
import 'info_view.dart';
import 'notification_settings_view.dart';
import 'stats_view.dart';

/// Shell con navegacion inferior: de 1 pantalla a 4 sin cambiar la estetica.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _tabs = [
    (title: 'Analizar', subtitle: 'Sube una MRI y clasifícala'),
    (title: 'Historial', subtitle: 'Tus análisis recientes'),
    (title: 'Panel', subtitle: 'Uso y distribución'),
    (title: 'Info', subtitle: 'Aprende sobre cada clase'),
    (title: 'Cuenta', subtitle: 'Perfil opcional'),
  ];

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AuthViewModel>().isLoggedIn;
    final tab = _tabs[_index];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        leadingWidth: 62,
        leading: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.md),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Icon(
              Icons.psychology_outlined,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.brandGradient,
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(AppRadius.md),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tab.title),
            const SizedBox(height: 2),
            Text(
              tab.subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notificaciones',
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const NotificationSettingsView(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: _StatusDot(loggedIn: loggedIn),
          ),
        ],
      ),
      body: Column(
        children: [
          const _OfflineBanner(),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: const [
                HomeViewBody(),
                HistoryView(),
                StatsView(),
                InfoView(),
                AuthView(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          border: Border(top: BorderSide(color: AppTheme.border)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) {
            setState(() => _index = i);
            // Refresca solo la pestana que se abre: el IndexedStack mantiene
            // vivos los ViewModels y, sin esto, historial/panel/diagnostico
            // mostrarian datos de antes de la ultima clasificacion o deploy.
            if (i == 1) {
              context.read<HistoryViewModel>().load();
            } else if (i == 2) {
              context.read<StatsViewModel>().load();
            } else if (i == 3) {
              context.read<SystemStatusViewModel>().load();
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.biotech_outlined),
              selectedIcon: Icon(Icons.biotech),
              label: 'Analizar',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'Historial',
            ),
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Panel',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Info',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Cuenta',
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner persistente cuando no hay conexión: deja claro qué modelo se usa.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ConnectivityService.instance,
      builder: (context, _) {
        if (ConnectivityService.instance.isOnline) {
          return const SizedBox.shrink();
        }
        return Material(
          color: AppTheme.warningSoft,
          child: SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    size: 18,
                    color: AppTheme.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Expanded(
                    child: Text(
                      'Sin conexión · modelo local ONNX · se sincronizará al reconectar',
                      style: TextStyle(
                        color: AppTheme.warning,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Indicador de sesion en el encabezado: punto verde si hay cuenta activa.
class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.loggedIn});

  final bool loggedIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: loggedIn ? const Color(0xFF7BE0A4) : Colors.white70,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            loggedIn ? 'Sesion' : 'Invitado',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reexpone el contenido del Home sin su propio Scaffold/AppBar
/// para que viva dentro del shell.
class HomeViewBody extends StatelessWidget {
  const HomeViewBody({super.key});

  @override
  Widget build(BuildContext context) => const HomeViewContent();
}
