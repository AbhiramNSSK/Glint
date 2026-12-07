import 'dart:convert';
import 'dart:typed_data';


import 'package:material_ui/material_ui.dart';


import '../../../app.dart';
import '../../../core/theme/docsuite_theme.dart';
import '../../../core/theme/shader_library.dart';
import '../../office_suite/data/conversion_compression_engine.dart';
import '../../office_suite/domain/converter_models.dart';
import '../data/pdf_editor_engine.dart';
import '../domain/editor_models.dart';


enum _EditorMode { organize, edit, redact, convertCompress, security }


/// Stage 4 Acrobat-Grade PDF Editor, True Redaction, Bi-Directional Converter,
/// and Smart PDF Compressor screen (wired to `/tools`).
class PdfEditorScreen extends StatefulWidget {
  const PdfEditorScreen({super.key});


  @override
  State<PdfEditorScreen> createState() => _PdfEditorScreenState();
}


class _PdfEditorScreenState extends State<PdfEditorScreen> {
  late final PdfEditorEngine _editorEngine;
  late final ConversionCompressionEngine _officeEngine;


  _EditorMode _mode = _EditorMode.organize;
  DocumentFormat _sourceFormat = DocumentFormat.pdf;
  DocumentFormat _targetFormat = DocumentFormat.docx;
  CompressionPreset _preset = CompressionPreset.balanced;


  String _statusBanner = 'Ready — 100% offline C++17 & Impeller workspace.';
  CompressionResult? _lastCompression;
  ConversionResult? _lastConversion;
  RedactionResult? _lastRedaction;


  final TextEditingController _watermarkCtrl = TextEditingController(
    text: 'CONFIDENTIAL',
  );
  final TextEditingController _batesPrefixCtrl = TextEditingController(
    text: 'DOC-',
  );


  @override
  void initState() {
    super.initState();
    _editorEngine = PdfEditorEngine();
    _officeEngine = ConversionCompressionEngine();
    _editorEngine.addTextBlock(
      const PdfTextEditBlock(
        id: 'txt_1',
        pageIndex: 0,
        bounds: Rect.fromLTWH(0.08, 0.12, 0.84, 0.08),
        text: 'Quarterly Engineering Architecture Review',
        fontFamily: 'Helvetica',
        fontSizePt: 16,
        weight: PdfFontWeight.bold,
      ),
    );
  }


  @override
  void dispose() {
    _watermarkCtrl.dispose();
    _batesPrefixCtrl.dispose();
    _editorEngine.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    final tokens = DocSuiteTokens.of(context);
    final scope = DocSuiteScope.of(context);


    return Scaffold(
      backgroundColor: tokens.canvasBase,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _editorEngine,
          builder: (context, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: GlassSurface(
                    tierProfile: scope.tierEngine.profile,
                    tiltController: scope.tiltController,
                    dense: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.tune_outlined,
                              color: tokens.accentPrimary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'PDF Editor & Office Studio',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: tokens.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                            Text(
                              '${_editorEngine.pages.length} pages',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(color: tokens.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _statusBanner,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: tokens.textSecondary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              _modeChip('Organize', _EditorMode.organize, tokens),
                              const SizedBox(width: 8),
                              _modeChip('Edit & Bates', _EditorMode.edit, tokens),
                              const SizedBox(width: 8),
                              _modeChip('True Redact', _EditorMode.redact, tokens),
                              const SizedBox(width: 8),
                              _modeChip(
                                'Convert & Compress',
                                _EditorMode.convertCompress,
                                tokens,
                              ),
                              const SizedBox(width: 8),
                              _modeChip('Security', _EditorMode.security, tokens),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: switch (_mode) {
                    _EditorMode.organize => _buildOrganizerView(tokens, scope),
                    _EditorMode.edit => _buildEditBatesView(tokens, scope),
                    _EditorMode.redact => _buildRedactionView(tokens, scope),
                    _EditorMode.convertCompress =>
                      _buildConvertCompressView(tokens, scope),
                    _EditorMode.security => _buildSecurityView(tokens, scope),
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }


  Widget _modeChip(String label, _EditorMode target, DocSuiteTokens tokens) {
    final selected = _mode == target;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _mode = target),
      selectedColor: tokens.accentPrimary.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        color: selected ? tokens.accentPrimary : tokens.textSecondary,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }


  Widget _buildOrganizerView(DocSuiteTokens tokens, DocSuiteScope scope) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: <Widget>[
              FilledButton.icon(
                onPressed: () {
                  _editorEngine.insertBlankPage(
                    atIndex: _editorEngine.pages.length,
                    template: BlankPageTemplate.lined,
                  );
                  scope.haptics.cropHandleSnap();
                  setState(() {
                    _statusBanner = 'Inserted lined page at end of document.';
                  });
                },
                icon: const Icon(Icons.note_add_outlined, size: 18),
                label: const Text('Insert Lined'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  final split = _editorEngine.splitAt(
                    (_editorEngine.pages.length ~/ 2) - 1,
                  );
                  setState(() {
                    _statusBanner =
                        'Split preview: Part A (${split.$1.length}p) / Part B (${split.$2.length}p).';
                  });
                },
                icon: const Icon(Icons.call_split_outlined, size: 18),
                label: const Text('Split'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: _editorEngine.pages.length,
            onReorder: (oldIndex, newIndex) {
              _editorEngine.reorderPage(oldIndex, newIndex);
              scope.haptics.cropHandleSnap();
              setState(() {
                _statusBanner = 'Reordered page ${oldIndex + 1}.';
              });
            },
            itemBuilder: (context, index) {
              final page = _editorEngine.pages[index];
              return Card(
                key: ValueKey<String>(page.pageId),
                margin: const EdgeInsets.only(bottom: 8),
                color: tokens.glassTintDense,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        tokens.accentPrimary.withValues(alpha: 0.16),
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: tokens.accentPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    page.isSynthetic
                        ? 'Synthetic (${page.template.name})'
                        : 'Page ${page.sourcePageIndex + 1}',
                    style: TextStyle(color: tokens.textPrimary),
                  ),
                  subtitle: Text(
                    'Rotation: ${page.rotationDegrees}° • '
                    '${page.widthPt.toInt()}×${page.heightPt.toInt()} pt',
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Rotate 90°',
                        icon: const Icon(Icons.rotate_right_outlined),
                        onPressed: () {
                          _editorEngine.rotatePage(index);
                          scope.haptics.cropHandleSnap();
                        },
                      ),
                      IconButton(
                        tooltip: 'Duplicate',
                        icon: const Icon(Icons.copy_outlined),
                        onPressed: () => _editorEngine.duplicatePage(index),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _editorEngine.pages.length > 1
                            ? () => _editorEngine.deletePage(index)
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }


  Widget _buildEditBatesView(DocSuiteTokens tokens, DocSuiteScope scope) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Single-Pass Vector XObject Watermark',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _watermarkCtrl,
                decoration: const InputDecoration(
                  labelText: 'Watermark text',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () {
                  final spec = WatermarkSpec(text: _watermarkCtrl.text.trim());
                  _editorEngine.setWatermark(spec);
                  final ops = _editorEngine.generateWatermarkXObjectOps(spec);
                  setState(() {
                    _statusBanner =
                        'Applied Form XObject /Wm0 (${ops.length} bytes, O(1) across all pages).';
                  });
                },
                child: const Text('Apply Vector Watermark'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Dynamic Header / Footer & Legal Bates Numbering',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _batesPrefixCtrl,
                decoration: const InputDecoration(
                  labelText: 'Bates prefix (e.g., DOC-)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.tonal(
                onPressed: () {
                  final spec = HeaderFooterBatesSpec(
                    batesPrefix: _batesPrefixCtrl.text.trim(),
                    batesStartNumber: 1,
                    batesDigits: 6,
                  );
                  _editorEngine.setHeaderFooterBates(spec);
                  setState(() {
                    _statusBanner =
                        'Bates stamp preview: ${spec.formatBates(0)} → '
                        '${spec.formatBates(_editorEngine.pages.length - 1)}';
                  });
                },
                child: const Text('Apply Bates Numbering'),
              ),
            ],
          ),
        ),
      ],
    );
  }


  Widget _buildRedactionView(DocSuiteTokens tokens, DocSuiteScope scope) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.gpp_maybe_outlined, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'True Content-Stream Redaction (Irreversible)',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Excises underlying PDF Tj/TJ glyph operators inside the marked '
                'bounding box so redacted text cannot be copied or extracted.',
                style: TextStyle(color: tokens.textSecondary),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  _editorEngine.addRedactionRect(
                    const RedactionRect(
                      id: 'redact_demo',
                      pageIndex: 0,
                      xPt: 95,
                      yPt: 685,
                      widthPt: 220,
                      heightPt: 25,
                    ),
                  );
                  final sampleStream = Uint8List.fromList(
                    utf8.encode(
                      'BT /F1 12 Tf 100 700 Td (Sensitive Account ID) Tj ET\n'
                      'BT /F1 12 Tf 100 620 Td (Public Summary Line) Tj ET\n',
                    ),
                  );
                  final result = _editorEngine.applyRedactions(
                    pageIndex: 0,
                    pageContentStream: sampleStream,
                  );
                  scope.haptics.signatureStampCommit();
                  setState(() {
                    _lastRedaction = result;
                    _statusBanner =
                        'Excised ${result.excisedGlyphOps} glyph operator(s) '
                        'across ${result.appliedRectCount} redaction zone(s).';
                  });
                },
                icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                label: const Text('Run True Content-Stream Redaction'),
              ),
              if (_lastRedaction != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  'Excised glyph ops: ${_lastRedaction!.excisedGlyphOps} • '
                  'Output stream: ${_lastRedaction!.redactedStream.length} bytes',
                  style: TextStyle(
                    color: tokens.accentPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }


  Widget _buildConvertCompressView(DocSuiteTokens tokens, DocSuiteScope scope) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Bi-Directional Offline Converter',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DropdownButtonFormField<DocumentFormat>(
                      initialValue: _sourceFormat,
                      decoration: const InputDecoration(
                        labelText: 'From',
                        border: OutlineInputBorder(),
                      ),
                      items: DocumentFormat.values
                          .map(
                            (f) => DropdownMenuItem<DocumentFormat>(
                              value: f,
                              child: Text(f.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _sourceFormat = v);
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.swap_horiz_outlined),
                  ),
                  Expanded(
                    child: DropdownButtonFormField<DocumentFormat>(
                      initialValue: _targetFormat,
                      decoration: const InputDecoration(
                        labelText: 'To',
                        border: OutlineInputBorder(),
                      ),
                      items: DocumentFormat.values
                          .map(
                            (f) => DropdownMenuItem<DocumentFormat>(
                              value: f,
                              child: Text(f.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _targetFormat = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () {
                  final sample = Uint8List.fromList(
                    utf8.encode('# DocSuite Export\nOffline bi-directional test.'),
                  );
                  final res = _officeEngine.convert(
                    sourceBytes: sample,
                    sourceFormat: _sourceFormat,
                    targetFormat: _targetFormat,
                    baseFileName: 'document',
                  );
                  setState(() {
                    _lastConversion = res;
                    _statusBanner =
                        'Converted → ${res.suggestedFileName} '
                        '(${res.outputBytes.length} bytes in ${res.elapsedMs} ms).';
                  });
                },
                child: const Text('Convert Offline'),
              ),
              if (_lastConversion != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  'Output: ${_lastConversion!.suggestedFileName} '
                  '(${_lastConversion!.outputBytes.length} B)',
                  style: TextStyle(color: tokens.accentPrimary),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Smart PDF Compressor',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: CompressionPreset.values.map((p) {
                  return ChoiceChip(
                    label: Text('${p.label} (${p.targetReductionHint})'),
                    selected: _preset == p,
                    onSelected: (_) => setState(() => _preset = p),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              FilledButton.tonal(
                onPressed: () {
                  final raw = Uint8List.fromList(
                    List<int>.generate(64 * 1024, (i) => (i % 64)),
                  );
                  final res = _officeEngine.compressPdf(
                    pdfBytes: raw,
                    preset: _preset,
                  );
                  setState(() {
                    _lastCompression = res;
                    _statusBanner =
                        'Compressed (${_preset.label}): '
                        '${res.reductionPercent.toStringAsFixed(1)}% smaller '
                        '(${res.originalBytes} → ${res.compressedBytes} B).';
                  });
                },
                child: const Text('Compress Document'),
              ),
              if (_lastCompression != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  'Saved ${_lastCompression!.reductionPercent.toStringAsFixed(1)}% • '
                  'Dedup streams: ${_lastCompression!.deduplicatedStreams} • '
                  'Duplicate fonts removed: ${_lastCompression!.removedDuplicateFonts}',
                  style: TextStyle(color: tokens.accentPrimary),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }


  Widget _buildSecurityView(DocSuiteTokens tokens, DocSuiteScope scope) {
    final policy = _editorEngine.securityPolicy;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        GlassSurface(
          tierProfile: scope.tierEngine.profile,
          tiltController: scope.tiltController,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'AES-256 Encryption & Permission Stripping',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SwitchListTile(
                title: const Text('AES-256-CBC Encryption'),
                value: policy.aes256Encrypt,
                onChanged: (v) => _editorEngine.updateSecurityPolicy(
                  PdfSecurityPolicy(
                    allowPrint: policy.allowPrint,
                    allowCopy: policy.allowCopy,
                    allowModify: policy.allowModify,
                    allowAnnotations: policy.allowAnnotations,
                    scrubMetadata: policy.scrubMetadata,
                    aes256Encrypt: v,
                  ),
                ),
              ),
              SwitchListTile(
                title: const Text('Scrub Author / XMP Metadata'),
                value: policy.scrubMetadata,
                onChanged: (v) => _editorEngine.updateSecurityPolicy(
                  PdfSecurityPolicy(
                    allowPrint: policy.allowPrint,
                    allowCopy: policy.allowCopy,
                    allowModify: policy.allowModify,
                    allowAnnotations: policy.allowAnnotations,
                    scrubMetadata: v,
                    aes256Encrypt: policy.aes256Encrypt,
                  ),
                ),
              ),
              SwitchListTile(
                title: const Text('Allow Copy / Text Extraction'),
                value: policy.allowCopy,
                onChanged: (v) => _editorEngine.updateSecurityPolicy(
                  PdfSecurityPolicy(
                    allowPrint: policy.allowPrint,
                    allowCopy: v,
                    allowModify: policy.allowModify,
                    allowAnnotations: policy.allowAnnotations,
                    scrubMetadata: policy.scrubMetadata,
                    aes256Encrypt: policy.aes256Encrypt,
                  ),
                ),
              ),
              Text(
                'ISO 32000-2 /P Permission Mask: '
                '0x${policy.toPermissionBitmask().toRadixString(16).toUpperCase()}',
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}