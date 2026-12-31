import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/knowledge_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `10-notebook-detail-briefing` — Notebook Detail, Auto Briefing & DLP Rules
/// Synced 1:1 from Stitch `design/stitch/screens/10-notebook-detail-briefing.html`.
class NotebookDetailScreen extends ConsumerStatefulWidget {
  const NotebookDetailScreen({
    super.key,
    required this.onBackToNotebooks,
    required this.onOpenChunkInspector,
    required this.onOpenOcrQueue,
    required this.onOpenChat,
  });

  final VoidCallback onBackToNotebooks;
  final VoidCallback onOpenChunkInspector;
  final VoidCallback onOpenOcrQueue;
  final VoidCallback onOpenChat;

  @override
  ConsumerState<NotebookDetailScreen> createState() =>
      _NotebookDetailScreenState();
}

class _NotebookDetailScreenState extends ConsumerState<NotebookDetailScreen> {
  RevealPhase _briefingPhase = RevealPhase.ready;
  Timer? _t1;
  Timer? _t2;

  void _regenerateBriefing() {
    _t1?.cancel();
    _t2?.cancel();
    setState(() => _briefingPhase = RevealPhase.loading);
    _t1 = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _briefingPhase = RevealPhase.emerging);
    });
    _t2 = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _briefingPhase = RevealPhase.ready);
    });
  }

  @override
  void dispose() {
    _t1?.cancel();
    _t2?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final kb = ref.watch(knowledgeProvider);
    final kbCtrl = ref.read(knowledgeProvider.notifier);
    final nb = kb.activeNotebook;
    final dlp = nb.dlpPolicy;

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          // Breadcrumb Sub-header (40px)
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: widget.onBackToNotebooks,
                  icon: const Icon(Icons.arrow_back, size: 14),
                  label: const Text('Sổ tay tri thức'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
                const SizedBox(width: 10),
                const Text('/', style: TextStyle(color: StudioTokens.textMuted)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    nb.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: widget.onOpenChat,
                  icon: const Icon(Icons.chat_bubble_outline, size: 14),
                  label: const Text('Hỏi đáp với Sổ tay này'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Full-width Notebook Header Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSurface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: StudioTokens.glassBorder(context)),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 10,
                                  children: [
                                    Text(
                                      nb.title,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    DropdownButton<String>(
                                      value: const [
                                        'CÔNG KHAI',
                                        'NỘI BỘ',
                                        'HẠN CHẾ',
                                        'MẬT',
                                      ].contains(nb.classification)
                                          ? nb.classification
                                          : 'NỘI BỘ',
                                      underline: const SizedBox.shrink(),
                                      items: const [
                                        'CÔNG KHAI',
                                        'NỘI BỘ',
                                        'HẠN CHẾ',
                                        'MẬT',
                                      ]
                                          .map(
                                            (c) => DropdownMenuItem(
                                              value: c,
                                              child: ClassificationBadge(
                                                label: c,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          kbCtrl.updateActivePolicy(
                                            classification: v,
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Lưu ý: Nếu chuyển sang mức MẬT, sổ tay sẽ tự động khóa cứng chỉ cho phép LLM Nội bộ (On-Prem).',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: StudioTokens.civicRed,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _regenerateBriefing,
                                  icon: const Icon(Icons.autorenew, size: 16),
                                  label: const Text('Tạo lại tóm tắt'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.icon(
                                  onPressed: widget.onOpenOcrQueue,
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text(
                                    'Tải lên tài liệu (PDF/DOCX/MD)',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2-Column Body (Left 68% + Right 32%)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // LEFT COLUMN (68%)
                          Expanded(
                            flex: 8,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Auto Executive Briefing Card with Aurora De-blur
                                AuroraDeblurReveal(
                                  phase: _briefingPhase,
                                  lowPowerMode: s.lowPowerMode,
                                  badgeText:
                                      'Đang tổng hợp tóm tắt từ Sổ tay cục bộ...',
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    color: StudioTokens.glassSurface(context),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            SovereignBreathingCrest(
                                              size: 18,
                                              outlined: false,
                                              lowPowerMode: s.lowPowerMode,
                                            ),
                                            const SizedBox(width: 8),
                                            const Expanded(
                                              child: Text(
                                                'Bản tóm tắt tổng quan (Cập nhật tự động)',
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                    StudioTokens.mobiBlueSoft,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '${nb.totalSources} tài liệu còn hiệu lực',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: StudioTokens.mobiBlue,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 20),
                                        for (int i = 0;
                                            i < nb.briefingBullets.length;
                                            i++)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 8,
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '0${i + 1}.',
                                                  style: StudioTheme.mono(
                                                    size: 11.5,
                                                    color:
                                                        StudioTokens.mobiBlue,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    nb.briefingBullets[i],
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: StudioTokens
                                                          .textSecondary,
                                                      height: 1.45,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Sources Table Card
                                Container(
                                  decoration: BoxDecoration(
                                    color: StudioTokens.glassSurface(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text(
                                              'Nguồn tài liệu trong Sổ tay',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              '${nb.sources.length} tệp gần nhất',
                                              style: StudioTheme.mono(
                                                size: 11,
                                                color:
                                                    StudioTokens.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Divider(height: 1),
                                      for (final src in nb.sources) ...[
                                        InkWell(
                                          onTap: () {
                                            kbCtrl.selectDocument(src.docId);
                                            widget.onOpenChunkInspector();
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 10,
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  flex: 4,
                                                  child: Text(
                                                    src.fileName,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: StudioTheme.mono(
                                                      size: 12,
                                                      weight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                                SizedBox(
                                                  width: 48,
                                                  child: Text(
                                                    src.format,
                                                    style: StudioTheme.mono(
                                                      size: 11,
                                                      color: StudioTokens
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(
                                                    '${src.pages} tr • ${src.chunkCount} đoạn',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: StudioTheme.mono(
                                                      size: 11,
                                                      color: StudioTokens
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 3,
                                                  child: Text(
                                                    src.indexStatus,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      color: src.mcpEnabled
                                                          ? StudioTokens
                                                              .mobiBlue
                                                          : StudioTokens
                                                              .textMuted,
                                                    ),
                                                  ),
                                                ),
                                                Switch(
                                                  value: src.mcpEnabled,
                                                  activeThumbColor:
                                                      StudioTokens.mobiBlue,
                                                  onChanged: (_) =>
                                                      kbCtrl.toggleSourceMcp(
                                                    src.docId,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const Divider(height: 1),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),

                          // RIGHT COLUMN (32%) — DLP & PII Rules for kb-mcp
                          Expanded(
                            flex: 4,
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: StudioTokens.glassSurface(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: StudioTokens.glassBorder(context),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.shield,
                                        size: 18,
                                        color: StudioTokens.piiViolet,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Quy tắc tự động che PII (kb-mcp)',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 20),
                                  _DlpCheckbox(
                                    label: 'Số CCCD / CMND (12 số, 63 mã tỉnh)',
                                    value: dlp.maskCccd,
                                    onChanged: (v) => kbCtrl.updateActivePolicy(
                                      dlpPolicy: dlp.copyWith(maskCccd: v),
                                    ),
                                  ),
                                  _DlpCheckbox(
                                    label: 'Số điện thoại Việt Nam (+84 / 0x)',
                                    value: dlp.maskPhone,
                                    onChanged: (v) => kbCtrl.updateActivePolicy(
                                      dlpPolicy: dlp.copyWith(maskPhone: v),
                                    ),
                                  ),
                                  _DlpCheckbox(
                                    label:
                                        'Mã số thuế doanh nghiệp & cá nhân (MST)',
                                    value: dlp.maskMst,
                                    onChanged: (v) => kbCtrl.updateActivePolicy(
                                      dlpPolicy: dlp.copyWith(maskMst: v),
                                    ),
                                  ),
                                  _DlpCheckbox(
                                    label: 'Địa chỉ IP nội bộ & API Keys / Token',
                                    value: dlp.maskIpKeys,
                                    onChanged: (v) => kbCtrl.updateActivePolicy(
                                      dlpPolicy: dlp.copyWith(maskIpKeys: v),
                                    ),
                                  ),
                                  _DlpCheckbox(
                                    label: 'Họ và tên công dân (NER cục bộ)',
                                    value: dlp.maskPersonNames,
                                    onChanged: (v) => kbCtrl.updateActivePolicy(
                                      dlpPolicy:
                                          dlp.copyWith(maskPersonNames: v),
                                    ),
                                  ),
                                  _DlpCheckbox(
                                    label:
                                        'Chế độ Bắt buộc trích dẫn (Strict Grounded)',
                                    value: dlp.strictGrounded,
                                    onChanged: (v) => kbCtrl.updateActivePolicy(
                                      dlpPolicy:
                                          dlp.copyWith(strictGrounded: v),
                                    ),
                                  ),
                                  const Divider(height: 20),
                                  OutlinedButton(
                                    onPressed: widget.onOpenChunkInspector,
                                    child: const Text(
                                      'Soi tài liệu & đoạn đã che →',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DlpCheckbox extends StatelessWidget {
  const _DlpCheckbox({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: CheckboxListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: StudioTokens.mobiBlue,
        value: value,
        onChanged: (v) => onChanged(v ?? value),
        title: Text(label, style: const TextStyle(fontSize: 12.5)),
      ),
    );
  }
}
