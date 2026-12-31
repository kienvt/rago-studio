import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/knowledge_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `23-mobile-quick-capture` — Mobile Quick Capture & Red-Stamp OCR Upload
/// Synced 1:1 from Stitch `design/stitch/screens/23-mobile-quick-capture.html`.
class MobileQuickCaptureView extends ConsumerStatefulWidget {
  const MobileQuickCaptureView({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  ConsumerState<MobileQuickCaptureView> createState() =>
      _MobileQuickCaptureViewState();
}

class _MobileQuickCaptureViewState
    extends ConsumerState<MobileQuickCaptureView> {
  String _classification = 'NỘI BỘ';
  bool _maskPiiBeforeSync = true;
  int _queuedExtra = 0;
  bool _pushed = false;
  String? _statusMsg;

  Future<void> _pushToKnowledgeBase() async {
    await ref.read(knowledgeProvider.notifier).uploadQuickDocument(
          fileName: 'Cong_van_412_UBND.pdf',
          content:
              'CÔNG VĂN SỐ 412/UBND-VX — UBND TP. HÀ NỘI\nBáo cáo triển khai Đề án 06 & Luật AI 134/2025.',
          enableOcr: true,
        );
    setState(() {
      _pushed = true;
      _statusMsg =
          'Đã đẩy ${2 + _queuedExtra} tệp qua kênh Tailscale lên hàng đợi OCR của rago-daemon.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final kb = ref.watch(knowledgeProvider);
    final g = GlassPalette.of(context);
    final totalQueued = 2 + _queuedExtra;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
      children: [
        // Header with back button
        Row(
          children: [
            LiquidGlassPill(
              onTap: widget.onBack,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chevron_left_rounded, size: 17, color: g.textPrimary),
                  Text(
                    'Quay lại',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: g.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Chụp & Nạp tài liệu',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: g.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Red-Stamp Document Scan Preview Frame
        LiquidGlassSurface(
          borderRadius: 18,
          blurSigma: 22,
          lowPowerMode: s.lowPowerMode,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tự động căn lề • OCR Tiếng Việt',
                      overflow: TextOverflow.ellipsis,
                      style:
                          StudioTheme.mono(size: 10.5, color: g.activeAccentFg),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: StudioTokens.civicRedSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Nhận diện dấu đỏ',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: StudioTokens.civicRed,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Simulated Official Dispatch Scan Document
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: g.isDark
                      ? const Color(0xFF141C2E)
                      : const Color(0xFFFDFEFE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: g.activeAccentFg.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: g.textPrimary,
                      ),
                    ),
                    Text(
                      'Độc lập - Tự do - Hạnh phúc',
                      style: TextStyle(fontSize: 10, color: g.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'CÔNG VĂN SỐ 412/UBND-VX',
                      style: StudioTheme.mono(
                        size: 11.5,
                        weight: FontWeight.w700,
                        color: g.activeAccentFg,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'UBND TP. HÀ NỘI',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: g.textSecondary,
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: StudioTokens.civicRed.withValues(alpha: 0.75),
                              width: 1.8,
                            ),
                            color: StudioTokens.civicRed.withValues(alpha: 0.1),
                          ),
                          child: const Text(
                            'DẤU',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: StudioTokens.civicRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _queuedExtra++),
                      icon: const Icon(Icons.photo_camera_outlined, size: 15),
                      label: const Text('Chụp trang mới'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _queuedExtra++),
                      icon: const Icon(Icons.upload_file_outlined, size: 15),
                      label: const Text('Chọn PDF/Ảnh'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Target Notebook & Classification Settings
        LiquidGlassSurface(
          borderRadius: 18,
          blurSigma: 22,
          lowPowerMode: s.lowPowerMode,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sổ tay đích',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: g.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: kb.activeNotebook.id,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: [
                  for (final nb in kb.notebooks)
                    DropdownMenuItem(
                      value: nb.id,
                      child: Text(nb.title, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) {
                  if (id != null) {
                    ref.read(knowledgeProvider.notifier).selectNotebook(id);
                  }
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Mức độ mật của tài liệu',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: g.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in const [
                    'CÔNG KHAI',
                    'NỘI BỘ',
                    'HẠN CHẾ',
                    'MẬT',
                  ])
                    LiquidGlassPill(
                      active: _classification == c,
                      onTap: () => setState(() => _classification = c),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Text(
                        c,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: _classification == c
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _classification == c
                              ? g.activeAccentFg
                              : g.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    size: 16,
                    color: StudioTokens.piiViolet,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Che PII (CCCD, SĐT, MST) trước khi đồng bộ lên máy trạm',
                      style: TextStyle(fontSize: 12, color: g.textPrimary),
                    ),
                  ),
                  Switch(
                    value: _maskPiiBeforeSync,
                    activeThumbColor: StudioTokens.mobiBlue,
                    onChanged: (v) => setState(() => _maskPiiBeforeSync = v),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Upload Queue Card
        LiquidGlassSurface(
          borderRadius: 18,
          blurSigma: 22,
          lowPowerMode: s.lowPowerMode,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Hàng đợi tải lên máy trạm ($totalQueued)',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: g.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    'Tailscale: Đã kết nối',
                    style: StudioTheme.mono(
                      size: 10.5,
                      color: StudioTokens.emerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Cong_van_412_UBND.pdf • 4 trang • 1,8 MB',
                style: StudioTheme.mono(size: 11.5, color: g.textPrimary),
              ),
              const SizedBox(height: 6),
              LuminousProgressBar(
                value: _pushed ? 1.0 : 0.72,
                lowPowerMode: s.lowPowerMode,
              ),
              const SizedBox(height: 4),
              Text(
                _pushed
                    ? '100% • Đã đồng bộ & lập chỉ mục FTS5+Vec'
                    : '72% • Đang xử lý OCR qua Tailscale...',
                style: TextStyle(fontSize: 11, color: g.textSecondary),
              ),
              const SizedBox(height: 10),
              Text(
                'Anh_chup_bien_ban_01.jpg • 1 trang • ${_pushed ? "Đã đồng bộ ✓" : "Sẵn sàng gửi"}',
                style: StudioTheme.mono(size: 11, color: g.textSecondary),
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: StudioTokens.emeraldSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusMsg!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: StudioTokens.emerald,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _pushToKnowledgeBase,
                icon: const Icon(Icons.cloud_upload_outlined, size: 16),
                label: Text('Đẩy lên Kho Tri thức ($totalQueued tệp)'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(40),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
