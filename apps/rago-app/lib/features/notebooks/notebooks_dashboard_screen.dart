import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/knowledge_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `09-notebooks-dashboard` — Local Knowledge Bases Overview (NotebookLM + MCP)
/// Synced 1:1 from Stitch `design/stitch/screens/09-notebooks-dashboard.html`.
class NotebooksDashboardScreen extends ConsumerStatefulWidget {
  const NotebooksDashboardScreen({
    super.key,
    required this.onBackToWorkspace,
    required this.onOpenNotebookDetail,
    required this.onOpenOcrQueue,
    required this.onOpenAcpManager,
  });

  final VoidCallback onBackToWorkspace;
  final VoidCallback onOpenNotebookDetail;
  final VoidCallback onOpenOcrQueue;
  final VoidCallback onOpenAcpManager;

  @override
  ConsumerState<NotebooksDashboardScreen> createState() =>
      _NotebooksDashboardScreenState();
}

class _NotebooksDashboardScreenState
    extends ConsumerState<NotebooksDashboardScreen> {
  String _filter = 'ALL';
  bool _mcpOnly = false;

  Future<void> _showCreateNotebookDialog() async {
    final titleCtrl = TextEditingController();
    String selectedClass = 'NỘI BỘ';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Tạo Sổ tay Tri thức Cục bộ mới'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên Sổ tay',
                    hintText: 'Ví dụ: Hồ sơ Đấu thầu Hạ tầng 2026',
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Mức độ mật dữ liệu:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in const [
                      'CÔNG KHAI',
                      'NỘI BỘ',
                      'HẠN CHẾ',
                      'MẬT',
                    ])
                      ChoiceChip(
                        label: Text(c),
                        selected: selectedClass == c,
                        onSelected: (_) => setLocal(() => selectedClass = c),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Tạo Sổ tay'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await ref.read(knowledgeProvider.notifier).createNotebook(
            title: titleCtrl.text.trim(),
            classification: selectedClass,
          );
    }
    titleCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final kb = ref.watch(knowledgeProvider);
    final kbCtrl = ref.read(knowledgeProvider.notifier);

    final filtered = kb.notebooks.where((nb) {
      if (_mcpOnly && !nb.mcpEnabled) return false;
      if (_filter == 'ALL') return true;
      return nb.classification.toUpperCase().contains(_filter);
    }).toList();

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          // Main Content Canvas (Top Bar & Left Rail now provided by StudioDesktopShell)
          Expanded(
            child: Row(
              children: [
                // Main Content Canvas
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header Row
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            const Text(
                              'Sổ tay Tri thức Cục bộ (MCP)',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: widget.onOpenOcrQueue,
                                  icon: const Icon(
                                    Icons.document_scanner_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    'Hàng đợi nạp & OCR (${kb.activeOcrCount})',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.icon(
                                  onPressed: _showCreateNotebookDialog,
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text('+ Tạo Sổ tay mới'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Filter Bar
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (final f in [
                                  ('ALL', 'Tất cả (${kb.notebooks.length})'),
                                  ('CÔNG KHAI', 'CÔNG KHAI'),
                                  ('NỘI BỘ', 'NỘI BỘ'),
                                  ('HẠN CHẾ', 'HẠN CHẾ'),
                                  ('MẬT', 'MẬT (Air-Gap)'),
                                ])
                                  InkWell(
                                    onTap: () => setState(() => _filter = f.$1),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _filter == f.$1
                                            ? StudioTokens.mobiBlueSoft
                                            : StudioTokens.bgSurface,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: _filter == f.$1
                                              ? StudioTokens.mobiBlue
                                              : StudioTokens.borderDefault,
                                        ),
                                      ),
                                      child: Text(
                                        f.$2,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: _filter == f.$1
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: _filter == f.$1
                                              ? StudioTokens.mobiBlue
                                              : StudioTokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Chỉ hiển thị đang bật MCP',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: StudioTokens.textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Switch(
                                  value: _mcpOnly,
                                  activeThumbColor: StudioTokens.mobiBlue,
                                  onChanged: (v) =>
                                      setState(() => _mcpOnly = v),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(height: 22),

                        // 3x2 Responsive Notebook Cards Grid
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final cols = constraints.maxWidth > 900
                                ? 3
                                : constraints.maxWidth > 560
                                    ? 2
                                    : 1;
                            final cardWidth =
                                (constraints.maxWidth - (16 * (cols - 1))) /
                                    cols;
                            return Wrap(
                              spacing: 16,
                              runSpacing: 16,
                              children: [
                                for (int i = 0; i < filtered.length; i++)
                                  SizedBox(
                                    width: cardWidth,
                                    child: _NotebookCard(
                                      notebook: filtered[i],
                                      highlightHalo: i == 0,
                                      lowPowerMode: s.lowPowerMode,
                                      onTap: () {
                                        kbCtrl.selectNotebook(filtered[i].id);
                                        widget.onOpenNotebookDetail();
                                      },
                                    ),
                                  ),
                              ],
                            );
                          },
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

class _NotebookCard extends StatelessWidget {
  const _NotebookCard({
    required this.notebook,
    required this.highlightHalo,
    required this.lowPowerMode,
    required this.onTap,
  });

  final NotebookModel notebook;
  final bool highlightHalo;
  final bool lowPowerMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSecret = notebook.classification.toUpperCase().contains('MẬT');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: LuminousRotatingHaloCard(
        active: highlightHalo,
        lowPowerMode: lowPowerMode,
        borderRadius: 8,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      notebook.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: StudioTokens.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ClassificationBadge(label: notebook.classification),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${notebook.totalSources} nguồn • ${notebook.totalChunks} đoạn',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: StudioTokens.textSecondary,
                ),
              ),
              if (isSecret) ...[
                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 14,
                      color: StudioTokens.civicRed,
                    ),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Khóa cứng LLM Nội bộ (On-Prem)',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: StudioTokens.civicRed,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const Divider(height: 22),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: notebook.mcpEnabled
                          ? StudioTokens.emerald
                          : StudioTokens.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      notebook.mcpEnabled
                          ? (isSecret ? 'MCP: Chỉ Nội bộ' : 'MCP: Đang bật')
                          : 'MCP: Đã tắt',
                      overflow: TextOverflow.ellipsis,
                      style: StudioTheme.mono(
                        size: 11,
                        color: notebook.mcpEnabled
                            ? StudioTokens.emerald
                            : StudioTokens.textMuted,
                      ),
                    ),
                  ),
                  Text(
                    notebook.updatedLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudioTokens.textMuted,
                    ),
                  ),
                ],
              ),
              if (highlightHalo) ...[
                const SizedBox(height: 10),
                LuminousProgressBar(
                  value: 0.75,
                  height: 4,
                  lowPowerMode: lowPowerMode,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

