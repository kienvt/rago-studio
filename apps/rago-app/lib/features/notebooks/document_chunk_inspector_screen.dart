import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `11-document-chunk-inspector` — Document & Chunk Inspector (3-Pane)
/// Synced 1:1 from Stitch `design/stitch/screens/11-document-chunk-inspector.html`.
class DocumentChunkInspectorScreen extends ConsumerStatefulWidget {
  const DocumentChunkInspectorScreen({
    super.key,
    required this.onBackToDetail,
    required this.onInsertCitationToChat,
  });

  final VoidCallback onBackToDetail;
  final VoidCallback onInsertCitationToChat;

  @override
  ConsumerState<DocumentChunkInspectorScreen> createState() =>
      _DocumentChunkInspectorScreenState();
}

class _DocumentChunkInspectorScreenState
    extends ConsumerState<DocumentChunkInspectorScreen> {
  bool _maskedMode = true;
  int _zoom = 100;
  int _selectedTocIdx = 3; // Điều 18. Giám sát con người (HITL)
  bool _excludedFromMcp = false;
  String? _toastMessage;

  static const _tocItems = [
    ('Chương I. Quy định chung (Điều 1–4)', 0),
    ('Chương II. Quản trị rủi ro AI', 0),
    ('Điều 16. Tiêu chí phân loại rủi ro', 1),
    ('Điều 18. Giám sát con người (HITL)', 1),
    ('Điều 19. Gắn nhãn nội dung do AI tạo', 1),
    ('Chương III. Báo cáo sự cố 72 giờ', 0),
    ('Phụ lục I. Biểu mẫu báo cáo', 0),
  ];

  void _showToast(String msg) {
    setState(() => _toastMessage = msg);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          // Breadcrumb Sub-header (40px) with Original | Masked Segmented Toggle
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: widget.onBackToDetail,
                  icon: const Icon(Icons.arrow_back, size: 14),
                  label: const Text('Chi tiết Sổ tay'),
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
                    'Nghi_dinh_142_2026_ND_CP.pdf',
                    overflow: TextOverflow.ellipsis,
                    style: StudioTheme.mono(size: 12.5, weight: FontWeight.w600),
                  ),
                ),
                LiquidGlassSurface(
                  borderRadius: 999,
                  blurSigma: 20,
                  showShadow: false,
                  padding: const EdgeInsets.all(2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ViewModeBtn(
                        label: 'Bản gốc cục bộ',
                        active: !_maskedMode,
                        highlightViolet: false,
                        onTap: () => setState(() => _maskedMode = false),
                      ),
                      _ViewModeBtn(
                        label: 'Bản đã che gửi Agent',
                        active: _maskedMode,
                        highlightViolet: true,
                        onTap: () => setState(() => _maskedMode = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 3-Column Body
          Expanded(
            child: Row(
              children: [
                // 1. LEFT COLUMN — HIERARCHICAL TOC OUTLINE (250px)
                Container(
                  width: 250,
                  decoration: BoxDecoration(
                    color: StudioTokens.glassSurface(context),
                    border: Border(
                      right: BorderSide(color: StudioTokens.glassBorder(context)),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(12),
                          children: [
                            Text(
                              'MỤC LỤC VĂN BẢN (36 trang)',
                              style: StudioTheme.mono(
                                size: 10.5,
                                color: StudioTokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (int i = 0; i < _tocItems.length; i++)
                              InkWell(
                                onTap: () =>
                                    setState(() => _selectedTocIdx = i),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  margin: EdgeInsets.only(
                                    left: _tocItems[i].$2 * 14.0,
                                    bottom: 3,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _selectedTocIdx == i
                                        ? StudioTokens.mobiBlueSoft
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _tocItems[i].$1,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: _selectedTocIdx == i
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: _selectedTocIdx == i
                                          ? StudioTokens.mobiBlue
                                          : StudioTokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Bottom Metadata Box
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSubtle(context),
                          border: Border(
                            top: BorderSide(color: StudioTokens.glassBorder(context)),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: StudioTokens.glassSurface(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: StudioTokens.glassBorder(context),
                            ),
                          ),
                          child: const Column(
                            children: [
                              _MetaLine('Số hiệu:', '142/2026/NĐ-CP', bold: true),
                              SizedBox(height: 4),
                              _MetaLine('Ban hành:', '15/01/2026'),
                              SizedBox(height: 4),
                              _MetaLine('Cơ quan:', 'Chính phủ'),
                              Divider(height: 12),
                              _MetaLine(
                                'Dấu đỏ OCR:',
                                'Đã xác nhận ✓',
                                accent: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. CENTER COLUMN — PAPER DOCUMENT PAGE VIEWER
                Expanded(
                  child: Container(
                    color: StudioTokens.bgContainer,
                    child: Column(
                      children: [
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: StudioTokens.glassSurface(context),
                            border: Border(
                              bottom:
                                  BorderSide(color: StudioTokens.glassBorder(context)),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Trang 12 / 36',
                                    style: StudioTheme.mono(
                                      size: 12,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  IconButton(
                                    onPressed: () => setState(
                                      () => _zoom = (_zoom - 10).clamp(80, 140),
                                    ),
                                    icon: const Icon(Icons.remove, size: 15),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Text(
                                    '$_zoom%',
                                    style: StudioTheme.mono(size: 11),
                                  ),
                                  IconButton(
                                    onPressed: () => setState(
                                      () => _zoom = (_zoom + 10).clamp(80, 140),
                                    ),
                                    icon: const Icon(Icons.add, size: 15),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: StudioTokens.mobiBlueSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Đoạn đang soi: #chunk_042',
                                  style: StudioTheme.mono(
                                    size: 11,
                                    color: StudioTokens.mobiBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 560),
                                child: Container(
                                  padding: const EdgeInsets.all(28),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.glassSurface(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'NGHỊ ĐỊNH 142/2026/NĐ-CP • CHƯƠNG II',
                                            style: StudioTheme.mono(
                                              size: 10.5,
                                              color: StudioTokens.textMuted,
                                            ),
                                          ),
                                          Text(
                                            'TRANG 12',
                                            style: StudioTheme.mono(
                                              size: 10.5,
                                              color: StudioTokens.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 22),
                                      const Opacity(
                                        opacity: 0.65,
                                        child: Text(
                                          'Điều 17. Trách nhiệm đánh giá tác động\n'
                                          '2. Tổ chức triển khai hệ thống trí tuệ nhân tạo có rủi ro cao phải lập hồ sơ đánh giá tác động quyền con người trước khi đưa vào vận hành chính thức.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            height: 1.55,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),

                                      // Highlighted Active Block: Điều 18
                                      LuminousRotatingHaloCard(
                                        lowPowerMode: s.lowPowerMode,
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  const Expanded(
                                                    child: Text(
                                                      'Điều 18. Giám sát con người (HITL)',
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: StudioTokens
                                                            .mobiBlue,
                                                      ),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: StudioTokens
                                                          .mobiBlueSoft,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        4,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '#chunk_042',
                                                      style: StudioTheme.mono(
                                                        size: 10.5,
                                                        color: StudioTokens
                                                            .mobiBlue,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 10),
                                              const Text(
                                                '1. Mọi quyết định hành chính có sự hỗ trợ của hệ thống AI rủi ro cao đều phải có cán bộ có thẩm quyền rà soát, kiểm tra tính hợp pháp và phê duyệt cuối cùng trước khi ban hành.',
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  height: 1.55,
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              Wrap(
                                                spacing: 4,
                                                runSpacing: 6,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  const Text(
                                                    '2. Trường hợp sai lệch hồ sơ công dân của',
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                    ),
                                                  ),
                                                  PiiTokenPill(
                                                    displayText: _maskedMode
                                                        ? '<PERSON_1>'
                                                        : 'Nguyễn Văn An',
                                                  ),
                                                  const Text(', số định danh'),
                                                  PiiTokenPill(
                                                    displayText: _maskedMode
                                                        ? '<CCCD_1>'
                                                        : '001092014829',
                                                  ),
                                                  const Text(', liên hệ'),
                                                  PiiTokenPill(
                                                    displayText: _maskedMode
                                                        ? '<PHONE_1>'
                                                        : '0912345678',
                                                  ),
                                                  const Text(
                                                    ', phải tạm dừng tự động hóa trong vòng 24 giờ.',
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      const Opacity(
                                        opacity: 0.65,
                                        child: Text(
                                          'Điều 19. Gắn nhãn nội dung do AI tạo\n'
                                          '1. Văn bản, hình ảnh hoặc âm thanh tổng hợp tự động phải gắn nhãn nhận diện rõ ràng theo chuẩn kỹ thuật quốc gia.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            height: 1.55,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. RIGHT COLUMN — CHUNK INSPECTOR (340px)
                Container(
                  width: 340,
                  decoration: BoxDecoration(
                    color: StudioTokens.glassSurface(context),
                    border: Border(
                      left: BorderSide(color: StudioTokens.glassBorder(context)),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(14),
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Đoạn #chunk_042',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.glassSubtle(context),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                  ),
                                  child: Text(
                                    'FTS5+Vec',
                                    style: StudioTheme.mono(size: 10.5),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '248 token • Điểm tương đồng 0.94',
                              style: StudioTheme.mono(
                                size: 11,
                                color: StudioTokens.textSecondary,
                              ),
                            ),
                            const Divider(height: 22),
                            const Text(
                              'Đường dẫn ngữ cảnh',
                              style: TextStyle(
                                fontSize: 11,
                                color: StudioTokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: StudioTokens.glassSubtle(context),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: StudioTokens.glassBorder(context),
                                ),
                              ),
                              child: Text(
                                'Chương II > Mục 3 > Điều 18',
                                style: StudioTheme.mono(size: 11),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Nội dung đã che gửi Agent (kb-mcp)',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            PiiBloomWaveContainer(
                              lowPowerMode: s.lowPowerMode,
                              padding: const EdgeInsets.all(10),
                              child: Text(
                                'Điều 18. Giám sát con người (HITL). Trường hợp sai lệch hồ sơ của <PERSON_1>, CCCD <CCCD_1>, SĐT <PHONE_1>, cán bộ tạm dừng tự động hóa trong 24 giờ.',
                                style: StudioTheme.mono(
                                  size: 11.5,
                                  height: 1.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Các thực thể đã ẩn danh trong đoạn này (3)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const _EntityRow(
                              '<PERSON_1>',
                              'Họ tên công dân (Đã che)',
                            ),
                            const SizedBox(height: 6),
                            const _EntityRow(
                              '<CCCD_1>',
                              'Căn cước 12 số (Đã che)',
                            ),
                            const SizedBox(height: 6),
                            const _EntityRow(
                              '<PHONE_1>',
                              'SĐT Việt Nam (Đã che)',
                            ),
                            if (_toastMessage != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: StudioTokens.mobiBlueSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  _toastMessage!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: StudioTokens.mobiBlue,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: StudioTokens.glassBorder(context)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  setState(
                                    () => _excludedFromMcp = !_excludedFromMcp,
                                  );
                                  _showToast(
                                    _excludedFromMcp
                                        ? 'Đã loại #chunk_042 khỏi ngữ cảnh MCP.'
                                        : 'Đã khôi phục #chunk_042 vào MCP.',
                                  );
                                },
                                child: Text(
                                  _excludedFromMcp
                                      ? 'Khôi phục MCP'
                                      : 'Loại khỏi MCP',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: widget.onInsertCitationToChat,
                                child: const Text(
                                  'Chèn vào Chat',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _ViewModeBtn extends StatelessWidget {
  const _ViewModeBtn({
    required this.label,
    required this.active,
    required this.highlightViolet,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool highlightViolet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? (highlightViolet
                  ? StudioTokens.piiVioletSoft
                  : StudioTokens.bgSurface)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: active
              ? Border.all(
                  color: highlightViolet
                      ? StudioTokens.piiVioletBorder
                      : StudioTokens.borderDefault,
                )
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: active
                ? (highlightViolet
                    ? StudioTokens.piiViolet
                    : StudioTokens.textPrimary)
                : StudioTokens.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine(
    this.k,
    this.v, {
    this.bold = false,
    this.accent = false,
  });

  final String k;
  final String v;
  final bool bold;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            k,
            overflow: TextOverflow.ellipsis,
            style: StudioTheme.mono(size: 10.5, color: StudioTokens.textSecondary),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            v,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: StudioTheme.mono(
              size: 10.5,
              weight: (bold || accent) ? FontWeight.w600 : FontWeight.w400,
              color: accent ? StudioTokens.mobiBlue : StudioTokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _EntityRow extends StatelessWidget {
  const _EntityRow(this.token, this.label);

  final String token;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: StudioTokens.glassSubtle(context),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: StudioTokens.glassBorder(context)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          PiiTokenPill(displayText: token),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: StudioTokens.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
