import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/haptics/haptic_controller.dart';
import 'core/motion/velocity_blur_layer.dart';
import 'core/security/privacy_curtain.dart';
import 'core/security/vault_key_manager.dart';
import 'core/theme/docsuite_theme.dart';
import 'core/theme/glass_surface.dart';
import 'core/theme/gyroscope_spec_rim.dart';
import 'core/theme/mesh_gradient_backdrop.dart';
import 'core/theme/shader_library.dart';
import 'core/tiering/hardware_tier.dart';
import 'core/tiering/hardware_tier_engine.dart';
import 'features/cloud_sync/firebase_desktop_sync_service.dart';
import 'features/suites/glint_desktop_parity_view.dart';
import 'features/workspace/data/workspace_database.dart';
import 'features/workspace/data/workspace_repository.dart';

/// Shared application dependency container initialized lazily for sub-320ms cold start.
class DocSuiteScope {
  DocSuiteScope({
    required this.tierEngine,
    required this.tiltController,
    required this.haptics,
    required this.keyManager,
    this.database,
    this.repository,
    FirebaseDesktopSyncService? syncService,
  }) : syncService = syncService ?? FirebaseDesktopSyncService();

  final HardwareTierEngine tierEngine;
  final TiltVectorController tiltController;
  final HapticController haptics;
  final VaultKeyManager keyManager;
  final FirebaseDesktopSyncService syncService;
  WorkspaceDatabase? database;
  WorkspaceRepository? repository;
}

class DocSuiteApp extends StatefulWidget {
  const DocSuiteApp({
    super.key,
    required this.scope,
    this.routerOverride,
  });

  final DocSuiteScope scope;
  final GoRouter? routerOverride;

  @override
  State<DocSuiteApp> createState() => _DocSuiteAppState();
}

class _DocSuiteAppState extends State<DocSuiteApp> {
  // Default to signature Glint Frosted Parchment Light theme (matches Desktop & hemvar.pages.dev)
  bool _isDark = false;
  bool _vaultLockEnabled = false;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    ShaderLibrary.instance.warmUp();
    widget.scope.tiltController.start();
    widget.scope.syncService.restore();
    _router = widget.routerOverride ?? _buildRouter();
  }

  void _openSyncSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GlintSyncSheet(syncService: widget.scope.syncService),
    );
  }

  GoRouter _buildRouter() {
    return GoRouter(
      initialLocation: '/workspace',
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          builder: (
            BuildContext context,
            GoRouterState state,
            StatefulNavigationShell navigationShell,
          ) {
            return _AppShellScaffold(
              scope: widget.scope,
              navigationShell: navigationShell,
              isDark: _isDark,
              onToggleTheme: () => setState(() => _isDark = !_isDark),
              vaultLockEnabled: _vaultLockEnabled,
              onToggleVault: () =>
                  setState(() => _vaultLockEnabled = !_vaultLockEnabled),
              onOpenSync: () => _openSyncSheet(context),
            );
          },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/workspace',
                  builder: (BuildContext context, GoRouterState state) {
                    return VelocityBlurLayer(
                      tierProfile: widget.scope.tierEngine.profile,
                      child: GlintHomeDashboard(
                        profile: widget.scope.tierEngine.profile,
                        tiltController: widget.scope.tiltController,
                        syncService: widget.scope.syncService,
                        onOpenSuites: () => context.go('/tools'),
                        onOpenScanner: () => context.go('/scanner'),
                        onOpenViewer: () => context.go('/viewer'),
                        onOpenSyncSheet: () => _openSyncSheet(context),
                      ),
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/tools',
                  builder: (BuildContext context, GoRouterState state) {
                    return GlintSuitesScreen(
                      profile: widget.scope.tierEngine.profile,
                      tiltController: widget.scope.tiltController,
                      syncService: widget.scope.syncService,
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/scanner',
                  builder: (BuildContext context, GoRouterState state) {
                    return _FeatureQuickView(
                      scope: widget.scope,
                      title: 'Smart Pocket Scanner',
                      subtitle:
                          'Deskew curved spines, apply Clean Page / Sharp Print / Night Reader filters, combine ID front & back, and sync straight to Glint Desktop.',
                      icon: Icons.document_scanner_rounded,
                      accent: const Color(0xFFD97706),
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/viewer',
                  builder: (BuildContext context, GoRouterState state) {
                    return _FeatureQuickView(
                      scope: widget.scope,
                      title: 'PDF & Office Viewer',
                      subtitle:
                          'Smooth 256px tile-pyramid reader for heavy PDFs, Word, Excel, PowerPoint, and EPUB with Night Reader mode, markups, and Read Aloud TTS.',
                      icon: Icons.picture_as_pdf_rounded,
                      accent: const Color(0xFF2563EB),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.scope.tierEngine,
      builder: (BuildContext context, _) {
        return MaterialApp.router(
          title: 'Glint — Open-Source PDF Studio',
          debugShowCheckedModeBanner: false,
          theme: DocSuiteTokens.buildThemeData(false),
          darkTheme: DocSuiteTokens.buildThemeData(true),
          themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
          routerConfig: _router,
          builder: (BuildContext context, Widget? child) {
            return PrivacyCurtainGate(
              vaultLockEnabled: _vaultLockEnabled,
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }
}

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({
    required this.scope,
    required this.navigationShell,
    required this.isDark,
    required this.onToggleTheme,
    required this.vaultLockEnabled,
    required this.onToggleVault,
    required this.onOpenSync,
  });

  final DocSuiteScope scope;
  final StatefulNavigationShell navigationShell;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final bool vaultLockEnabled;
  final VoidCallback onToggleVault;
  final VoidCallback onOpenSync;

  @override
  Widget build(BuildContext context) {
    final TierProfile profile = scope.tierEngine.profile;
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);

    return Scaffold(
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: MeshGradientBackdrop(tierProfile: profile),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                // Unified Glint Top Bar (exact match to Glint Desktop)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: GlassSurface(
                    tierProfile: profile,
                    tiltController: scope.tiltController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(20)),
                    child: Row(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/glint_logo.png',
                            width: 34,
                            height: 34,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Text(
                                    'Glint',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontSize: 16),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.amberSoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'PRO OSS',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? const Color(0xFFFCD34D)
                                            : const Color(0xFF78350F),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                'PDF Studio · Synced',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        ListenableBuilder(
                          listenable: scope.syncService,
                          builder: (_, __) => IconButton(
                            tooltip: 'Google Sign-In & Cloud Sync',
                            onPressed: onOpenSync,
                            icon: Icon(
                              scope.syncService.connected
                                  ? Icons.cloud_done_rounded
                                  : Icons.cloud_outlined,
                              color: scope.syncService.connected
                                  ? tokens.accentEmerald
                                  : tokens.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Toggle Biometric Privacy Lock',
                          onPressed: onToggleVault,
                          icon: Icon(
                            vaultLockEnabled
                                ? Icons.shield_rounded
                                : Icons.shield_outlined,
                            color: vaultLockEnabled
                                ? tokens.accentPrimary
                                : tokens.textPrimary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Switch Frosted Parchment / Obsidian Dark',
                          onPressed: onToggleTheme,
                          icon: Icon(
                            isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: navigationShell),
                // Floating Frosted Bottom Pill Navigation
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: GlassSurface(
                    tierProfile: profile,
                    tiltController: scope.tiltController,
                    dense: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(28)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: <Widget>[
                        _NavPill(
                          label: 'Home',
                          icon: Icons.home_rounded,
                          selected: navigationShell.currentIndex == 0,
                          onTap: () => navigationShell.goBranch(0),
                        ),
                        _NavPill(
                          label: 'Suites',
                          icon: Icons.grid_view_rounded,
                          selected: navigationShell.currentIndex == 1,
                          onTap: () => navigationShell.goBranch(1),
                        ),
                        _NavPill(
                          label: 'Scan',
                          icon: Icons.document_scanner_rounded,
                          selected: navigationShell.currentIndex == 2,
                          onTap: () => navigationShell.goBranch(2),
                        ),
                        _NavPill(
                          label: 'Viewer',
                          icon: Icons.picture_as_pdf_rounded,
                          selected: navigationShell.currentIndex == 3,
                          onTap: () => navigationShell.goBranch(3),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);
    return InkWell(
      borderRadius: const BorderRadius.all(Radius.circular(22)),
      onTap: () {
        HapticController.instance.cropHandleSnap();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? tokens.textPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              color: selected ? tokens.canvasBase : tokens.textSecondary,
              size: 19,
            ),
            if (selected) ...<Widget>[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: tokens.canvasBase,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeatureQuickView extends StatelessWidget {
  const _FeatureQuickView({
    required this.scope,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  final DocSuiteScope scope;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          padding: const EdgeInsets.all(26),
          borderRadius: const BorderRadius.all(Radius.circular(22)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, size: 32, color: accent),
              ),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18)),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, height: 1.5, color: tokens.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
