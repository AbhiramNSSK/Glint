import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';


import 'core/haptics/haptic_controller.dart';
import 'core/security/vault_key_manager.dart';
import 'core/theme/docsuite_theme.dart';
import 'core/theme/shader_library.dart';
import 'core/tiering/hardware_tier_engine.dart';
import 'features/editor/presentation/pdf_editor_screen.dart';
import 'features/scanner/presentation/scanner_screen.dart';
import 'features/viewer/presentation/document_viewer_screen.dart';
import 'features/workspace/data/workspace_database.dart';
import 'features/workspace/data/workspace_repository.dart';


/// Inherited dependency container shared across all DocSuite screens.
class DocSuiteScope extends InheritedWidget {
  const DocSuiteScope({
    super.key,
    required this.tierEngine,
    required this.tiltController,
    required this.haptics,
    required this.keyManager,
    this.database,
    this.repository,
    required super.child,
  });


  final HardwareTierEngine tierEngine;
  final TiltVectorController tiltController;
  final HapticController haptics;
  final VaultKeyManager keyManager;
  final WorkspaceDatabase? database;
  final WorkspaceRepository? repository;


  static DocSuiteScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<DocSuiteScope>();
    assert(scope != null, 'No DocSuiteScope found in widget tree.');
    return scope!;
  }


  @override
  bool updateShouldNotify(DocSuiteScope oldWidget) =>
      tierEngine != oldWidget.tierEngine ||
      tiltController != oldWidget.tiltController ||
      database != oldWidget.database ||
      repository != oldWidget.repository;
}


/// Root DocSuite application (Stage 4: Workspace + Scanner + Viewer + Editor/Tools).
class DocSuiteApp extends StatefulWidget {
  const DocSuiteApp({
    super.key,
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
  final WorkspaceDatabase? database;
  final WorkspaceRepository? repository;


  @override
  State<DocSuiteApp> createState() => _DocSuiteAppState();
}


class _DocSuiteAppState extends State<DocSuiteApp> {
  late final GoRouter _router;


  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: '/workspace',
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return _DocSuiteShell(navigationShell: navigationShell);
          },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/workspace',
                  builder: (context, state) => const _WorkspaceHomeView(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/scanner',
                  builder: (context, state) => const ScannerScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/viewer',
                  builder: (context, state) => const DocumentViewerScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/tools',
                  builder: (context, state) => const PdfEditorScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }


  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return DocSuiteScope(
      tierEngine: widget.tierEngine,
      tiltController: widget.tiltController,
      haptics: widget.haptics,
      keyManager: widget.keyManager,
      database: widget.database,
      repository: widget.repository,
      child: MaterialApp.router(
        title: 'DocSuite',
        debugShowCheckedModeBanner: false,
        theme: DocSuiteTheme.light(),
        darkTheme: DocSuiteTheme.dark(),
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    );
  }
}


class _DocSuiteShell extends StatelessWidget {
  const _DocSuiteShell({required this.navigationShell});


  final StatefulNavigationShell navigationShell;


  @override
  Widget build(BuildContext context) {
    final tokens = DocSuiteTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.canvasBase,
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (idx) => navigationShell.goBranch(
          idx,
          initialLocation: idx == navigationShell.currentIndex,
        ),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Workspace',
          ),
          NavigationDestination(
            icon: Icon(Icons.document_scanner_outlined),
            selectedIcon: Icon(Icons.document_scanner),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Viewer',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Tools',
          ),
        ],
      ),
    );
  }
}


class _WorkspaceHomeView extends StatelessWidget {
  const _WorkspaceHomeView();


  @override
  Widget build(BuildContext context) {
    final tokens = DocSuiteTokens.of(context);
    final scope = DocSuiteScope.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'DocSuite Workspace',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Stages 1–4 active: Liquid Glass • Zero-Copy Scanner • '
                'Tile-Pyramid Viewer & Crypto Sign • PDF Editor, True Redaction '
                '& Offline Office Converter.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: tokens.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}