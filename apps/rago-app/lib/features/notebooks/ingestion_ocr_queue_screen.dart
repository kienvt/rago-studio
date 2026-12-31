import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/knowledge_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `12-ingestion-ocr-queue` — Ingestion, Vietnamese Red-Stamp OCR & Indexing Queue
/// Synced 1:1 from Stitch `design/stitch/screens/12-ingestion-ocr-queue.html`.
class IngestionOcrQueueScreen extends ConsumerStatefulWidget {
  const IngestionOcrQueueScreen({
    super.key,
    required this.onBackToNotebooks,
    required this.onInspectDocument,
  });

  final VoidCallback onBackToNotebooks;
  final VoidCallback onInspectDocument;

  @override
  ConsumerState<IngestionOcrQueueScreen> createState() =>
      _IngestionOcrQueueScreenState();
}

class _IngestionOcrQueueScreenState
    extends ConsumerState<IngestionOcrQueueScreen> {
  bool _enableRedStampOcr = true;

  Future<void> _showQuickIngestDialog() async {
    final nameCtrl = TextEditingController(text: 'Cong_van_2026_Moi.md');
    final contentCtrl = TextEditingController(
      text:
          'Chương I. Quy định triển khai\nĐiều 1. Tiếp nhận hồ sơ công dân CCCD 001095012345, SĐT 0912345678.\n',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nạp tài liệu mới vào Sổ tay cục bộ'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên tệp nguồn'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: contentCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Nội dung trích xuất / Markdown',
                ),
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
            child: const Text('Nạp & Lập chỉ mục'),
          ),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await ref.read(knowledgeProvider.notifier).uploadQuickDocument(
            fileName: nameCtrl.text.trim(),
            content: contentCtrl.text,
            enableOcr: _enableRedStampOcr,
          );
    }
    nameCtrl.dispose();
    contentCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final kb = ref.watch(knowledgeProvider);
    final kbCtrl = ref.read(knowledgeProvider.notifier);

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
                const Expanded(
                  child: Text(
                    'Hàng đợi Nạp tài liệu, OCR Dấu đỏ & Lập chỉ mục',
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Row
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          const Text(
                            'Hàng đợi Nạp tài liệu, OCR Dấu đỏ & Lập chỉ mục',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton.icon(
                                onPressed: kbCtrl.toggleQueuePaused,
                                icon: Icon(
                                  kb.queuePaused
                                      ? Icons.play_circle_outline
                                      : Icons.pause_circle_outline,
                                  size: 16,
                                ),
                                label: Text(
                                  kb.queuePaused
                                      ? 'Tiếp tục hàng đợi'
                                      : 'Tạm dừng hàng đợi',
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: kb.failedJobCount == 0
                                    ? null
                                    : () {
                                        for (final j in kb.jobs) {
                                          if (j.stage == 'failed') {
                                            kbCtrl.retryJob(j.id);
                                          }
                                        }
                                      },
                                icon: const Icon(
                                  Icons.refresh,
                                  size: 16,
                                  color: StudioTokens.civicRed,
                                ),
                                label: Text(
                                  'Thử lại mục lỗi (${kb.failedJobCount})',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Upload Dropzone Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSurface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: StudioTokens.mobiBlue,
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: StudioTokens.mobiBlueSoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.upload_file,
                                    color: StudioTokens.mobiBlue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Kéo thả tệp PDF scan dấu đỏ, DOCX, Markdown hoặc ảnh bảng biểu vào đây',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Xử lý cục bộ hoàn toàn, tự động che giấu dữ liệu nhạy cảm (PII) trước khi lập chỉ mục.',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: StudioTokens.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                FilledButton.icon(
                                  onPressed: _showQuickIngestDialog,
                                  icon: const Icon(Icons.folder_open, size: 16),
                                  label: const Text('Chọn tệp từ máy tính'),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'Sổ tay đích: ',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: StudioTokens.textSecondary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: StudioTokens.glassSubtle(context),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: StudioTokens.glassBorder(context),
                                        ),
                                      ),
                                      child: Text(
                                        kb.activeNotebook.title,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ClassificationBadge(
                                      label: kb.activeNotebook.classification,
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Checkbox(
                                      value: _enableRedStampOcr,
                                      activeColor: StudioTokens.mobiBlue,
                                      onChanged: (v) => setState(
                                        () => _enableRedStampOcr = v ?? true,
                                      ),
                                    ),
                                    const Text(
                                      'Bật OCR nhận diện dấu đỏ & bảng biểu tiếng Việt',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3 Engine Status Cards
                      const Row(
                        children: [
                          Expanded(
                            child: _EngineCard(
                              label: 'Động cơ OCR tiếng Việt',
                              badge: 'Đang chạy (2 luồng)',
                              title: 'VietOCR / PaddleOCR Nội bộ',
                              subtitle: 'Nhận diện dấu đỏ & cấu trúc bảng',
                            ),
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: _EngineCard(
                              label: 'Mô hình Vector Embedding',
                              badge: 'Ưu tiên GPU',
                              title: 'RTX 3060 API (192.168.10.25)',
                              subtitle: 'Tự hạ về CPU INT8 khi mất kết nối',
                            ),
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: _EngineCard(
                              label: 'Chỉ mục cục bộ',
                              badge: 'Sẵn sàng truy vấn',
                              title: 'SQLite FTS5 + sqlite-vec',
                              subtitle: 'Đã nạp 12.480 đoạn • SQLCipher',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Pipeline Queue List
                      Container(
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSurface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: StudioTokens.glassBorder(context)),
                        ),
                        child: Column(
                          children: [
                            for (int i = 0; i < kb.jobs.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              _JobRow(
                                job: kb.jobs[i],
                                lowPowerMode: s.lowPowerMode,
                                onRetry: () => kbCtrl.retryJob(kb.jobs[i].id),
                                onCancel: () => kbCtrl.cancelJob(kb.jobs[i].id),
                                onInspect: () {
                                  if (kb.jobs[i].docId != null) {
                                    kbCtrl.selectDocument(kb.jobs[i].docId!);
                                  }
                                  widget.onInspectDocument();
                                },
                              ),
                            ],
                          ],
                        ),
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

class _EngineCard extends StatelessWidget {
  const _EngineCard({
    required this.label,
    required this.badge,
    required this.title,
    required this.subtitle,
  });

  final String label;
  final String badge;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: StudioTokens.glassSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioTokens.glassBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: StudioTokens.textSecondary,
                  ),
                ),
              ),
              Text(
                badge,
                style: StudioTheme.mono(size: 10.5, color: StudioTokens.mobiBlue),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: StudioTheme.mono(size: 12.5, weight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: StudioTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _JobRow extends StatelessWidget {
  const _JobRow({
    required this.job,
    required this.lowPowerMode,
    required this.onRetry,
    required this.onCancel,
    required this.onInspect,
  });

  final IngestionJobModel job;
  final bool lowPowerMode;
  final VoidCallback onRetry;
  final VoidCallback onCancel;
  final VoidCallback onInspect;

  @override
  Widget build(BuildContext context) {
    final isActive = job.stage == 'ocr' || job.stage == 'embedding';
    final isFailed = job.stage == 'failed';
    final isCompleted = job.stage == 'completed';

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(
            isFailed
                ? Icons.error_outline
                : isCompleted
                    ? Icons.description_outlined
                    : Icons.picture_as_pdf_outlined,
            size: 19,
            color: isFailed ? StudioTokens.civicRed : StudioTokens.mobiBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job.fileName,
                  overflow: TextOverflow.ellipsis,
                  style: StudioTheme.mono(size: 12, weight: FontWeight.w600),
                ),
                Text(
                  job.metaLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    color: StudioTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              job.stageLabel,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: isFailed
                    ? StudioTokens.civicRed
                    : isCompleted
                        ? StudioTokens.mobiBlue
                        : StudioTokens.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 170,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LuminousProgressBar(
                  value: job.progressPct / 100.0,
                  height: 6,
                  lowPowerMode: lowPowerMode || !isActive,
                ),
                const SizedBox(height: 4),
                Text(
                  '${job.progressPct}% • ${job.engine}',
                  overflow: TextOverflow.ellipsis,
                  style: StudioTheme.mono(
                    size: 10.5,
                    color: StudioTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (isFailed)
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: StudioTokens.civicRed,
                side: const BorderSide(color: StudioTokens.civicRed),
              ),
              child: const Text('Thử lại'),
            )
          else if (isCompleted)
            OutlinedButton(
              onPressed: onInspect,
              child: const Text('Soi tài liệu'),
            )
          else
            OutlinedButton(
              onPressed: onCancel,
              child: const Text('Hủy'),
            ),
        ],
      ),
    );

    if (isActive && job.stage == 'ocr') {
      return Padding(
        padding: const EdgeInsets.all(6),
        child: LuminousRotatingHaloCard(
          lowPowerMode: lowPowerMode,
          child: content,
        ),
      );
    }
    return Container(
      color: isFailed ? StudioTokens.civicRedSoft.withValues(alpha: 0.45) : null,
      child: content,
    );
  }
}
