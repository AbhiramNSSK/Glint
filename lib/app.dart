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
  });

  final HardwareTierEngine tierEngine;
  final TiltVectorController tiltController;
  final HapticController haptics;
  final VaultKeyManager keyManager;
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
  bool _isDark = true;
  bool _vaultLockEnabled = false;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    ShaderLibrary.instance.warmUp();
    widget.scope.tiltController.start();
    _router = widget.routerOverride ?? _buildRouter();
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
            );
          },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/workspace',
                  builder: (BuildContext context, GoRouterState state) {
                    return _Stage1WorkspacePlaceholder(scope: widget.scope);
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/scanner',
                  builder: (BuildContext context, GoRouterState state) {
                    return _StagePlaceholderView(
                      scope: widget.scope,
                      title: 'Smart Scanner & QR',
                      subtitle: 'Stage 2 OpenCV + GLSL pipeline initializing...',
                      icon: Icons.document_scanner_rounded,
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
                    return _StagePlaceholderView(
                      scope: widget.scope,
                      title: 'PDF & Office Viewer',
                      subtitle: 'Stage 3 256px LRU tile pyramid ready to bind...',
                      icon: Icons.picture_as_pdf_rounded,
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
                    return _StagePlaceholderView(
                      scope: widget.scope,
                      title: 'Convert, Sign & Redact',
                      subtitle: 'Stage 4 C++17 stream & PKCS#12 engine...',
                      icon: Icons.auto_fix_high_rounded,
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
          title: 'DocSuite Zero-OCR',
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
  });

  final DocSuiteScope scope;
  final StatefulNavigationShell navigationShell;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final bool vaultLockEnabled;
  final VoidCallback onToggleVault;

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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: GlassSurface(
                    tierProfile: profile,
                    tiltController: scope.tiltController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(20)),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.layers_rounded, color: tokens.accentPrimary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'DocSuite Engine',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                'Tier: ${profile.tier.name} · ${profile.targetRefreshHz}Hz · ${(profile.glassBlurScale * 100).round()}% Kawase',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Toggle Privacy Vault',
                          onPressed: onToggleVault,
                          icon: Icon(
                            vaultLockEnabled
                                ? Icons.shield_rounded
                                : Icons.shield_outlined,
                            color: tokens.textPrimary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Switch Frosted Quartz / Obsidian Prism',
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
                    borderRadius: const BorderRadius.all(Radius.circular(26)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: <Widget>[
                        _NavPill(
                          label: 'Vault',
                          icon: Icons.folder_copy_rounded,
                          selected: navigationShell.currentIndex == 0,
                          onTap: () => navigationShell.goBranch(0),
                        ),
                        _NavPill(
                          label: 'Scan',
                          icon: Icons.document_scanner_rounded,
                          selected: navigationShell.currentIndex == 1,
                          onTap: () => navigationShell.goBranch(1),
                        ),
                        _NavPill(
                          label: 'Reader',
                          icon: Icons.picture_as_pdf_rounded,
                          selected: navigationShell.currentIndex == 2,
                          onTap: () => navigationShell.goBranch(2),
                        ),
                        _NavPill(
                          label: 'Tools',
                          icon: Icons.auto_fix_high_rounded,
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
    final Color fg = selected ? tokens.accentPrimary : tokens.textSecondary;
    return InkWell(
      borderRadius: const BorderRadius.all(Radius.circular(18)),
      onTap: () {
        HapticController.instance.cropHandleSnap();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: fg, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stage1WorkspacePlaceholder extends StatelessWidget {
  const _Stage1WorkspacePlaceholder({required this.scope});

  final DocSuiteScope scope;

  @override
  Widget build(BuildContext context) {
    final TierProfile profile = scope.tierEngine.profile;
    return VelocityBlurLayer(
      tierProfile: profile,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: <Widget>[
          GlassSurface(
            tierProfile: profile,
            tiltController: scope.tiltController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Hardware Benchmark Profile',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'GPU: ${profile.gpuRenderer}\n'
                  'RAM: ${(profile.physicalRamBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB '
                  '(Tile Cache Cap: ${(profile.maxTileCacheBytes / (1024 * 1024)).round()} MB)\n'
                  'Probe Time: ${(profile.benchmarkDurationMicros / 1000.0).toStringAsFixed(2)} ms\n'
                  'C++ Workers: ${profile.cppWorkerThreads} · Motion Taps: ${profile.motionBlurTaps}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StagePlaceholderView extends StatelessWidget {
  const _StagePlaceholderView({
    required this.scope,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final DocSuiteScope scope;
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 42, color: tokens.accentPrimary),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
