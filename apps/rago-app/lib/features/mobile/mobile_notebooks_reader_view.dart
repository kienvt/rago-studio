import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../core/daemon/knowledge_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `22-mobile-notebooks-reader` — Mobile Notebooks & Source Reader (iOS 26 Liquid Glass)
/// Synced 1:1 from Stitch `design/stitch/screens/22-mobile-notebooks-reader.html`.
class MobileNotebooksReaderView extends ConsumerStatefulWidget {
  const MobileNotebooksReaderView({
    super.key,
    required this.onOpenQuickCapture,
    required this.onOpenSecurityLock,
    required this.onAskAgentAboutChunk,
  });

  final VoidCallback onOpenQuickCapture;
  final VoidCallback onOpenSecurityLock;
  final ValueChanged<String> onAskAgentAboutChunk;

  @override
  ConsumerState<MobileNotebooksReaderView> createState() =>
      _MobileNotebooksReaderViewState();
}

class _MobileNotebooksReaderViewState
    extends ConsumerState<MobileNotebooksReaderView> {
  String _filter = 'ALL';
  String _query = '';
  bool _ch1Expanded = false;
  bool _ch2Expanded = true;
  bool _maskedView = true;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final kb = ref.watch(knowledgeProvider);
    final kbCtrl = ref.read(knowledgeProvider.notifier);
    final g = GlassPalette.of(context);

    final filtered = kb.notebooks.where((nb) {
      if (_filter != 'ALL' && !nb.classification.contains(_filter)) {
        return false;
      }
      if (_query.trim().isNotEmpty &&
          !nb.title.toLowerCase().contains(_query.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
      children: [
        // Header + Quick Capture Button
        Row(
          children: [
            Expanded(
              child: Text(
                'Sổ tay Tri thức',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: g.textPrimary,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: widget.onOpenQuickCapture,
              icon: const Icon(Icons.add_a_photo_outlined, size: 14),
              label: const Text('+ Nạp nhanh'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Search Bar
        LiquidGlassSurface(
          borderRadius: 999,
          blurSigma: 20,
          showShadow: false,
          lowPowerMode: s.lowPowerMode,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(fontSize: 13, color: g.textPrimary),
            decoration: InputDecoration(
              hintText: 'Tìm sổ tay, nghị định, hồ sơ...',
              hintStyle: TextStyle(fontSize: 12.5, color: g.textMuted),
              prefixIcon: Icon(Icons.search_rounded, size: 17, color: g.textMuted),
              prefixIconConstraints: const BoxConstraints(minWidth: 28),
              filled: false,
              hoverColor: Colors.transparent,
              focusColor: Colors.transparent,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Classification Filter Glass Pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final item in [
                ('ALL', 'Tất cả (${kb.notebooks.length})'),
                ('NỘI BỘ', 'NỘI BỘ'),
                ('HẠN CHẾ', 'HẠN CHẾ'),
                ('MẬT', 'MẬT'),
              ]) ...[
                LiquidGlassPill(
                  active: _filter == item.$1,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  onTap: () => setState(() => _filter = item.$1),
                  child: Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: _filter == item.$1
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _filter == item.$1
                          ? g.activeAccentFg
                          : g.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Notebook Cards
        for (final nb in filtered) ...[
          InkWell(
            onTap: () => kbCtrl.selectNotebook(nb.id),
            borderRadius: BorderRadius.circular(16),
            child: LiquidGlassSurface(
              borderRadius: 16,
              blurSigma: 20,
              lowPowerMode: s.lowPowerMode,
              borderColor: kb.activeNotebook.id == nb.id
                  ? g.activeAccentFg.withValues(alpha: 0.55)
                  : null,
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          nb.title,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: g.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ClassificationBadge(label: nb.classification),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${nb.totalSources} nguồn • ${nb.mcpEnabled ? "Đang mở MCP • FTS5+Vec" : "Chỉ chạy On-Prem Air-Gap"}',
                    style: StudioTheme.mono(size: 11, color: g.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Expandable Document Outline Accordion (`22-mobile-notebooks-reader.html`)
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
                  Icon(Icons.account_tree_outlined, size: 16, color: g.activeAccentFg),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Mục lục văn bản đang đọc',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: g.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                'Luat_AI_134_2025.pdf',
                style: StudioTheme.mono(size: 11, color: g.activeAccentFg),
              ),
              const SizedBox(height: 10),

              // Chương I accordion
              InkWell(
                onTap: () => setState(() => _ch1Expanded = !_ch1Expanded),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(
                        _ch1Expanded
                            ? Icons.expand_more_rounded
                            : Icons.chevron_right_rounded,
                        size: 17,
                        color: g.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Chương I — Quy định chung (Điều 1–7)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: g.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_ch1Expanded)
                Padding(
                  padding: const EdgeInsets.only(left: 22, bottom: 6),
                  child: Text(
                    'Điều 1 — Phạm vi điều chỉnh & Đối tượng áp dụng',
                    style: TextStyle(fontSize: 12, color: g.textSecondary),
                  ),
                ),

              // Chương II accordion
              InkWell(
                onTap: () => setState(() => _ch2Expanded = !_ch2Expanded),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(
                        _ch2Expanded
                            ? Icons.expand_more_rounded
                            : Icons.chevron_right_rounded,
                        size: 17,
                        color: g.activeAccentFg,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Chương II — Phân loại rủi ro & Giám sát',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: g.activeAccentFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_ch2Expanded) ...[
                Padding(
                  padding: const EdgeInsets.only(left: 22, top: 2, bottom: 4),
                  child: Text(
                    'Điều 11 — Hệ thống AI rủi ro cao',
                    style: TextStyle(fontSize: 12, color: g.textSecondary),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(left: 18, top: 2, bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: g.activeAccentBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Điều 12 — Trách nhiệm thẩm định dữ liệu',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: g.activeAccentFg,
                    ),
                  ),
                ),
              ],

              Divider(height: 16, color: g.divider),

              // Chunk Reader Header + Masked | Original Liquid Glass Toggle
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Điều 12 • Khoản 3 (Trang 9)',
                      overflow: TextOverflow.ellipsis,
                      style: StudioTheme.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: g.textPrimary,
                      ),
                    ),
                  ),
                  LiquidGlassSurface(
                    borderRadius: 999,
                    blurSigma: 16,
                    showShadow: false,
                    lowPowerMode: s.lowPowerMode,
                    padding: const EdgeInsets.all(2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MiniToggle(
                          label: 'Đã che PII',
                          active: _maskedView,
                          onTap: () => setState(() => _maskedView = true),
                        ),
                        _MiniToggle(
                          label: 'Bản gốc',
                          active: !_maskedView,
                          onTap: () => setState(() => _maskedView = false),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: g.glassSubtleTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: g.divider),
                ),
                child: _maskedView
                    ? Wrap(
                        spacing: 4,
                        runSpacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Trước khi triển khai mô hình trí tuệ nhân tạo tại',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: g.textPrimary,
                            ),
                          ),
                          const PiiTokenPill(displayText: '<DON_VI_1>'),
                          Text(
                            ', cán bộ phụ trách',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: g.textPrimary,
                            ),
                          ),
                          const PiiTokenPill(displayText: '<PERSON_2>'),
                          Text(
                            'phải hoàn thiện báo cáo kiểm định an toàn dữ liệu và lưu trữ biên bản điện tử.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: g.textPrimary,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        'Trước khi triển khai mô hình trí tuệ nhân tạo tại Cục Chuyển đổi số Quốc gia, cán bộ phụ trách Nguyễn Văn Minh phải hoàn thiện báo cáo kiểm định an toàn dữ liệu và lưu trữ biên bản điện tử.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: g.textPrimary,
                        ),
                      ),
              ),
              const SizedBox(height: 12),

              FilledButton(
                onPressed: () => widget.onAskAgentAboutChunk(
                  'Giải thích nghĩa vụ thẩm định dữ liệu theo Điều 12 Khoản 3 Luật AI 134/2025 và danh mục biểu mẫu cần lập.',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(38),
                ),
                child: const Text('Hỏi Agent về đoạn tri thức này ›'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniToggle extends StatelessWidget {
  const _MiniToggle({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          gradient: active
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [g.activeLensTop, g.activeLensBottom],
                )
              : null,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? g.activeAccentFg : g.textSecondary,
          ),
        ),
      ),
    );
  }
}
