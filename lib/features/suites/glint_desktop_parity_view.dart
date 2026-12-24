import 'package:material_ui/material_ui.dart';

import '../../core/theme/docsuite_theme.dart';
import '../../core/theme/glass_surface.dart';
import '../../core/theme/gyroscope_spec_rim.dart';
import '../../core/tiering/hardware_tier.dart';
import '../cloud_sync/firebase_desktop_sync_service.dart';

class GlintSuiteInfo {
  const GlintSuiteInfo({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.tools,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<String> tools;
}

const List<GlintSuiteInfo> kGlintSuites = <GlintSuiteInfo>[
  GlintSuiteInfo(
    eyebrow: 'Suite 01',
    title: 'Create & Convert',
    subtitle: 'Office, images, scan filters, OCR, Web Capture, Portfolios & Distiller.',
    icon: Icons.note_add_rounded,
    color: Color(0xFF2563EB),
    tools: <String>[
      'Create Blank / Text PDF',
      'Office → PDF (DOCX, XLSX, PPTX)',
      'Scan & Image Filters (Clean / Sharp / Night)',
      'Web Capture (URL → Offline PDF)',
      'Export PDF → DOCX / XLSX / PPTX / HTML / RTF / PS',
      'PDF Portfolios (Mixed File Container)',
      'Distiller Print Profiles',
    ],
  ),
  GlintSuiteInfo(
    eyebrow: 'Suite 02',
    title: 'Edit & Design',
    subtitle: 'Prompt AI edits, overlays, headers, watermarks, 3D & Express templates.',
    icon: Icons.auto_awesome_rounded,
    color: Color(0xFFD97706),
    tools: <String>[
      'Prompt-Based AI Document Editing',
      'Inline Text, Callout, Ink & Highlight',
      'Headers, Footers & Dynamic Page Numbers',
      'Watermarks & Page Backgrounds',
      'Links, Metadata & Embedded Attachments',
      '3D CAD & Rich Media Preview',
      'Express Templates (Deck / Flyer / Social / Report)',
    ],
  ),
  GlintSuiteInfo(
    eyebrow: 'Suite 03',
    title: 'Organize Pages',
    subtitle: 'Merge, split, reorder, extract, delete, rotate, crop & bookmarks.',
    icon: Icons.layers_rounded,
    color: Color(0xFF0D9488),
    tools: <String>[
      'Combine / Merge Files with Reorder',
      'Split PDF by Page Count or Bookmarks',
      'Insert, Extract, Replace & Delete Pages',
      'Rotate, Crop Margins (CropBox) & Renumber',
      'Nested Bookmarks / Outline Tree Editor',
    ],
  ),
  GlintSuiteInfo(
    eyebrow: 'Suite 04',
    title: 'Forms & E-Sign',
    subtitle: 'Auto-detect forms, formulas, Fill & Sign, bulk send & Ed25519 certs.',
    icon: Icons.draw_rounded,
    color: Color(0xFF7C3AED),
    tools: <String>[
      'Prepare Form (Auto-Detect Fields)',
      'Calculated & Validated Formula Fields',
      'Fill & Sign Pad + Typed Signatures',
      'Request E-Signatures & Bulk Send',
      'Reusable HTML Web Form Export',
      'Ed25519 + SHA-256 Digital Certificates',
    ],
  ),
  GlintSuiteInfo(
    eyebrow: 'Suite 05',
    title: 'Review, Spaces & AI',
    subtitle: 'Cited PDF chat, Spaces, Audio Overviews, stamps & file compare.',
    icon: Icons.forum_rounded,
    color: Color(0xFF059669),
    tools: <String>[
      'AI Assistant (Offline RAG + Gemini / OpenAI / Ollama)',
      'PDF Spaces & Spoken Audio Overviews',
      'Comment, Sticky Notes & Audio Markups',
      'Shared Review Threads (Synced)',
      'Built-in & Custom Dynamic Stamps',
      'Compare Files (Side-by-Side Word Diff)',
    ],
  ),
  GlintSuiteInfo(
    eyebrow: 'Suite 06',
    title: 'Protect & Automate',
    subtitle: 'True permanent redaction, Bates numbering, optimize, PDF/A & batches.',
    icon: Icons.shield_rounded,
    color: Color(0xFFDC2626),
    tools: <String>[
      'True Permanent Redaction & Metadata Scrub',
      'Bates Numbering (Legal / Medical)',
      'Smart Compress (Lossless / Balanced / Ultra)',
      'WCAG / PDF-UA Audit & PDF/A-2b Fixer',
      'Read Aloud Text-to-Speech',
      'Action Wizard Folder Batch Runner',
      'Layers, GeoJSON & Calibrated Measure Tool',
    ],
  ),
];

/// Home Dashboard matching Glint Desktop's hero, stats, 6 suites, and synced recents.
class GlintHomeDashboard extends StatelessWidget {
  const GlintHomeDashboard({
    super.key,
    required this.profile,
    required this.tiltController,
    required this.syncService,
    required this.onOpenSuites,
    required this.onOpenScanner,
    required this.onOpenViewer,
    required this.onOpenSyncSheet,
  });

  final TierProfile profile;
  final TiltVectorController tiltController;
  final FirebaseDesktopSyncService syncService;
  final VoidCallback onOpenSuites;
  final VoidCallback onOpenScanner;
  final VoidCallback onOpenViewer;
  final VoidCallback onOpenSyncSheet;

  @override
  Widget build(BuildContext context) {
    final tokens = DocSuiteTokens.of(context);
    return ListenableBuilder(
      listenable: syncService,
      builder: (context, _) {
        final recents = (syncService.vault['recents'] as List?) ?? const [];
        final spaces = (syncService.vault['spaces'] as List?) ?? const [];

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: <Widget>[
            // Hero Card (exact match to Glint Desktop HomeView)
            GlassSurface(
              tierProfile: profile,
              tiltController: tiltController,
              padding: const EdgeInsets.all(20),
              borderRadius: const BorderRadius.all(Radius.circular(22)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/glint_logo.png',
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: tokens.amberSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'OPEN SOURCE · DESKTOP SYNC',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: tokens.isDark
                                      ? const Color(0xFFFCD34D)
                                      : const Color(0xFF78350F),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Every PDF tool, effortlessly smooth.',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontSize: 22,
                                    height: 1.12,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Scan sharp pages, edit, sign, truly redact, compare, and sync seamlessly with Glint Desktop via Google Sign-In.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.textPrimary,
                          foregroundColor: tokens.canvasBase,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: onOpenScanner,
                        icon: const Icon(Icons.document_scanner_rounded, size: 17),
                        label: const Text('Smart Scan'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tokens.accentPrimary,
                          side: BorderSide(color: tokens.accentPrimary.withValues(alpha: 0.35)),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: onOpenSyncSheet,
                        icon: Icon(
                          syncService.connected
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_outlined,
                          size: 17,
                        ),
                        label: Text(
                          syncService.connected ? 'Synced' : 'Google Sync',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 2x2 Stats Grid (matches Glint Desktop Home stats)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.05,
              children: <Widget>[
                _StatTile(label: 'TOOL SUITES', value: '6 Complete', tokens: tokens),
                _StatTile(label: 'SYNCED PDFs', value: '${recents.length}', tokens: tokens),
                _StatTile(label: 'PDF SPACES', value: '${spaces.length}', tokens: tokens),
                _StatTile(label: 'DISPLAY', value: '${profile.targetRefreshHz} Hz Glass', tokens: tokens),
              ],
            ),
            const SizedBox(height: 18),

            // Quick Suite Grid Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'All-in-One Studio Suites',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16),
                ),
                TextButton(
                  onPressed: onOpenSuites,
                  child: const Text('Explore all →'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 6 Suites Compact Cards
            ...kGlintSuites.map((s) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassSurface(
                  tierProfile: profile,
                  tiltController: tiltController,
                  padding: const EdgeInsets.all(15),
                  borderRadius: const BorderRadius.all(Radius.circular(18)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onOpenSuites,
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: s.color.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(s.icon, color: s.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${s.eyebrow} · ${s.title}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
                      ],
                    ),
                  ),
                ),
              );
            }),

            // Synced Recents from Glint Desktop
            if (recents.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Recent (Synced from Desktop)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 8),
              ...recents.take(5).map((item) {
                final map = item as Map<dynamic, dynamic>;
                final name = (map['name'] ?? 'Document.pdf').toString();
                final pages = (map['pageCount'] ?? 1).toString();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GlassSurface(
                    tierProfile: profile,
                    tiltController: tiltController,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    borderRadius: const BorderRadius.all(Radius.circular(16)),
                    child: InkWell(
                      onTap: onOpenViewer,
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.picture_as_pdf_rounded, color: tokens.accentPrimary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                                Text('$pages pages · Synced', style: TextStyle(fontSize: 11.5, color: tokens.textSecondary)),
                              ],
                            ),
                          ),
                          Icon(Icons.arrow_forward_ios_rounded, size: 13, color: tokens.textSecondary),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.tokens,
  });

  final String label;
  final String value;
  final DocSuiteTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.glassTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.hairlineBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive All-Suites view including the signature True Redaction slider.
class GlintSuitesScreen extends StatefulWidget {
  const GlintSuitesScreen({
    super.key,
    required this.profile,
    required this.tiltController,
    required this.syncService,
  });

  final TierProfile profile;
  final TiltVectorController tiltController;
  final FirebaseDesktopSyncService syncService;

  @override
  State<GlintSuitesScreen> createState() => _GlintSuitesScreenState();
}

class _GlintSuitesScreenState extends State<GlintSuitesScreen> {
  int _selectedSuite = 0;
  double _redactSlider = 0.55;

  @override
  Widget build(BuildContext context) {
    final tokens = DocSuiteTokens.of(context);
    final suite = kGlintSuites[_selectedSuite];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: <Widget>[
        // Suite pill switcher
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List<Widget>.generate(kGlintSuites.length, (i) {
              final s = kGlintSuites[i];
              final selected = i == _selectedSuite;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: selected,
                  showCheckmark: false,
                  label: Text(s.title),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? tokens.canvasBase : tokens.textPrimary,
                  ),
                  selectedColor: tokens.textPrimary,
                  backgroundColor: tokens.glassTint,
                  shape: StadiumBorder(side: BorderSide(color: tokens.hairlineBorder)),
                  onSelected: (_) => setState(() => _selectedSuite = i),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),

        GlassSurface(
          tierProfile: widget.profile,
          tiltController: widget.tiltController,
          padding: const EdgeInsets.all(20),
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: suite.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(suite.icon, color: suite.color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          suite.eyebrow.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: suite.color,
                          ),
                        ),
                        Text(
                          suite.title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(suite.subtitle, style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
              const SizedBox(height: 16),
              ...suite.tools.map((tool) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: tokens.isDark
                        ? const Color.fromRGBO(255, 255, 255, 0.04)
                        : const Color.fromRGBO(17, 22, 37, 0.03),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.hairlineBorder),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.check_circle_rounded, size: 17, color: suite.color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tool,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        // Signature True Redaction Interactive Check (matching hemvar.pages.dev & Desktop)
        if (_selectedSuite == 5) ...<Widget>[
          const SizedBox(height: 14),
          GlassSurface(
            tierProfile: widget.profile,
            tiltController: widget.tiltController,
            padding: const EdgeInsets.all(18),
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'True Redaction Interactive Check',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 112,
                    width: double.infinity,
                    child: Stack(
                      children: <Widget>[
                        Container(
                          color: const Color(0xFF0F172A),
                          padding: const EdgeInsets.all(14),
                          alignment: Alignment.centerLeft,
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text('BASIC BLACK BOX:', style: TextStyle(color: Color(0xFFF59E0B), fontSize: 10, fontWeight: FontWeight.w800)),
                              SizedBox(height: 4),
                              Text('Text remains selectable underneath.', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: _redactSlider,
                          heightFactor: 1,
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Color(0xFF064E3B),
                              border: Border(right: BorderSide(color: Color(0xFF38BDF8), width: 2)),
                            ),
                            padding: const EdgeInsets.all(14),
                            alignment: Alignment.centerLeft,
                            child: const SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: NeverScrollableScrollPhysics(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Text('GLINT TRUE REDACT:', style: TextStyle(color: Color(0xFF34D399), fontSize: 10, fontWeight: FontWeight.w800)),
                                  SizedBox(height: 4),
                                  Text('Permanently stripped from PDF stream.', style: TextStyle(color: Colors.white, fontSize: 12)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Slider(
                  value: _redactSlider,
                  onChanged: (v) => setState(() => _redactSlider = v),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Google Sign-In & Cloud Sync Sheet shared 1:1 with Glint Desktop (`desktop-93918`).
class GlintSyncSheet extends StatelessWidget {
  const GlintSyncSheet({super.key, required this.syncService});

  final FirebaseDesktopSyncService syncService;

  @override
  Widget build(BuildContext context) {
    final tokens = DocSuiteTokens.of(context);
    return ListenableBuilder(
      listenable: syncService,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
          decoration: BoxDecoration(
            color: tokens.canvasBase,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset('assets/glint_logo.png', width: 42, height: 42),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Google Sign-In & Cloud Sync',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tokens.textPrimary),
                        ),
                        Text(
                          'Shares vault with Glint Desktop (desktop-93918)',
                          style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: syncService.connected
                      ? tokens.accentEmerald.withValues(alpha: 0.10)
                      : tokens.glassTint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: syncService.connected
                        ? tokens.accentEmerald.withValues(alpha: 0.35)
                        : tokens.hairlineBorder,
                  ),
                ),
                child: Text(
                  syncService.connected
                      ? '${syncService.displayName} (${syncService.email})\n${syncService.statusMessage}'
                      : syncService.statusMessage,
                  style: TextStyle(fontSize: 12.5, color: tokens.textPrimary),
                ),
              ),
              const SizedBox(height: 14),
              if (!syncService.connected)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.textPrimary,
                      foregroundColor: tokens.canvasBase,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: syncService.busy ? null : syncService.signInWithGoogle,
                    icon: const Icon(Icons.account_circle_rounded),
                    label: Text(syncService.busy ? 'Signing in…' : 'Continue with Google'),
                  ),
                )
              else
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.accentPrimary,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: syncService.busy ? null : syncService.pullVault,
                        icon: const Icon(Icons.cloud_download_rounded, size: 17),
                        label: const Text('Pull'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.textPrimary,
                          foregroundColor: tokens.canvasBase,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: syncService.busy ? null : syncService.pushVault,
                        icon: const Icon(Icons.cloud_upload_rounded, size: 17),
                        label: const Text('Backup'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Sign out',
                      onPressed: syncService.signOut,
                      icon: Icon(Icons.logout_rounded, color: tokens.accentDanger),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
