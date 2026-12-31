import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `05-new-session-picker` — New Session & Context Picker
/// Synced 1:1 from Stitch `design/stitch/screens/05-new-session-picker.html`.
class NewSessionPickerScreen extends ConsumerStatefulWidget {
  const NewSessionPickerScreen({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  ConsumerState<NewSessionPickerScreen> createState() =>
      _NewSessionPickerScreenState();
}

class _NewSessionPickerScreenState
    extends ConsumerState<NewSessionPickerScreen> {
  final _titleCtrl = TextEditingController();
  bool _mountAiLaw = true;
  bool _mountDataSec = true;
  bool _mountSecret = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final ctrl = ref.read(studioProvider.notifier);

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          // Contextual sub-header (40px)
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
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.arrow_back, size: 14),
                  label: const Text('Quay lại phiên chat'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Tạo phiên làm việc mới',
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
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
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Khởi tạo phiên Agent mới',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Chọn Agent thực thi (ACP / On-Prem), chế độ làm việc, nguồn tri thức MCP và giới hạn mức độ mật trước khi bắt đầu.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: StudioTokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Session title input
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSurface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: StudioTokens.glassBorder(context)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tên phiên (tùy chọn)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _titleCtrl,
                              decoration: const InputDecoration(
                                hintText:
                                    'Ví dụ: Thẩm định dự thảo Nghị định chuyển đổi số 2026',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2-column config grid: Agent + Mode
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _SectionBox(
                              title: '1. CHỌN AGENT THỰC THI (ACP)',
                              trailing: '4 khả dụng',
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final item in const [
                                    (
                                      'acp:agy',
                                      'agy acp',
                                      'Sẵn sàng • MCP & Lập kế hoạch'
                                    ),
                                    (
                                      'acp:pi-acp',
                                      'pi-acp',
                                      'Sẵn sàng • Nhẹ, tối ưu mã nguồn'
                                    ),
                                    (
                                      'acp:claude-agent-acp',
                                      'claude-agent-acp',
                                      'Phân tích văn bản dài'
                                    ),
                                    (
                                      'rago:on-prem',
                                      'LLM Nội bộ (On-Prem)',
                                      'Cục bộ 100% • Bắt buộc cho MẬT'
                                    ),
                                  ])
                                    SizedBox(
                                      width: 192,
                                      child: InkWell(
                                        onTap: () => ctrl.setActiveAgent(item.$1),
                                        child: CivicHaloCard(
                                          active: s.activeAgentId == item.$1,
                                          lowPowerMode: s.lowPowerMode,
                                          child: Padding(
                                            padding: const EdgeInsets.all(10),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.$2,
                                                  style: StudioTheme.mono(
                                                    size: 12,
                                                    weight: FontWeight.w600,
                                                    color: s.activeAgentId ==
                                                            item.$1
                                                        ? StudioTokens.mobiBlue
                                                        : StudioTokens
                                                            .textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  item.$3,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color: StudioTokens
                                                        .textSecondary,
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
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _SectionBox(
                              title: '2. CHẾ ĐỘ LÀM VIỆC',
                              trailing: 'Kiểm soát quyền hạn',
                              child: Column(
                                children: [
                                  for (final m in const [
                                    (
                                      'ask',
                                      Icons.menu_book_outlined,
                                      'Hỏi đáp',
                                      'Chỉ đọc, không sửa tệp'
                                    ),
                                    (
                                      'plan',
                                      Icons.fact_check_outlined,
                                      'Lập kế hoạch',
                                      'Lập phương án & xin duyệt trước khi thao tác'
                                    ),
                                    (
                                      'code',
                                      Icons.terminal,
                                      'Lập trình & Sửa tệp',
                                      'Cho phép gọi công cụ trong Sandbox có HITL'
                                    ),
                                  ])
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: InkWell(
                                        onTap: () => ctrl.setActiveMode(m.$1),
                                        borderRadius: BorderRadius.circular(14),
                                        child: Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: s.activeMode == m.$1
                                                ? StudioTokens.mobiBlueSoft
                                                : StudioTokens.bgSurface,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: s.activeMode == m.$1
                                                  ? StudioTokens.mobiBlue
                                                  : StudioTokens.borderDefault,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                m.$2,
                                                size: 18,
                                                color: s.activeMode == m.$1
                                                    ? StudioTokens.mobiBlue
                                                    : StudioTokens
                                                        .textSecondary,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      m.$3,
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: s.activeMode ==
                                                                m.$1
                                                            ? StudioTokens
                                                                .mobiBlue
                                                            : StudioTokens
                                                                .textPrimary,
                                                      ),
                                                    ),
                                                    Text(
                                                      m.$4,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        color: StudioTokens
                                                            .textSecondary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Row 2: MCP Notebooks + Classification & High-Water Mark
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _SectionBox(
                              title: '3. GẮN SỔ TAY TRI THỨC CỤC BỘ (MCP)',
                              trailing: 'FTS5+Vec',
                              child: Column(
                                children: [
                                  CheckboxListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    value: _mountAiLaw,
                                    onChanged: (v) =>
                                        setState(() => _mountAiLaw = v ?? true),
                                    title: const Text(
                                      'Văn bản Luật AI 2025–2026',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                    secondary:
                                        const ClassificationBadge(label: 'NỘI BỘ'),
                                  ),
                                  CheckboxListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    value: _mountDataSec,
                                    onChanged: (v) => setState(
                                      () => _mountDataSec = v ?? true,
                                    ),
                                    title: const Text(
                                      'Quy chế Bảo mật dữ liệu',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                    secondary:
                                        const ClassificationBadge(label: 'HẠN CHẾ'),
                                  ),
                                  CheckboxListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    value: _mountSecret,
                                    onChanged: (v) {
                                      final checked = v ?? false;
                                      setState(() => _mountSecret = checked);
                                      if (checked) {
                                        ctrl.setClassification('MẬT');
                                      }
                                    },
                                    title: const Text(
                                      'Hồ sơ mật nội bộ Q1 (tự khóa On-Prem)',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                    secondary:
                                        const ClassificationBadge(label: 'MẬT'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _SectionBox(
                              title: '4. MỨC ĐỘ MẬT TỐI ĐA & ĐỊNH TUYẾN',
                              trailing: 'High-Water Mark',
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final lvl in const [
                                        'CÔNG KHAI',
                                        'NỘI BỘ',
                                        'HẠN CHẾ',
                                        'MẬT',
                                      ])
                                        InkWell(
                                          onTap: () =>
                                              ctrl.setClassification(lvl),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          child: Opacity(
                                            opacity: s.classification == lvl
                                                ? 1.0
                                                : 0.55,
                                            child:
                                                ClassificationBadge(label: lvl),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: s.classification == 'MẬT'
                                          ? StudioTokens.civicRedSoft
                                          : StudioTokens.amberSoft,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: s.classification == 'MẬT'
                                            ? StudioTokens.civicRed
                                            : StudioTokens.amberBorder,
                                      ),
                                    ),
                                    child: Text(
                                      s.classification == 'MẬT'
                                          ? 'Khóa cứng Air-Gap: Phiên MẬT bị chặn gọi mọi cloud ACP agent, chỉ định tuyến qua On-Prem LLM nội bộ.'
                                          : 'Quy tắc High-Water Mark: Kho PII tự động che CCCD, SĐT, MST trước khi gửi tới mô hình / ACP agent.',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        height: 1.45,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Divider(color: StudioTokens.glassBorder(context)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: widget.onClose,
                            child: const Text('Hủy'),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: widget.onClose,
                            icon: const Icon(Icons.play_arrow, size: 17),
                            label: const Text('Bắt đầu phiên Agent'),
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

class _SectionBox extends StatelessWidget {
  const _SectionBox({
    required this.title,
    required this.trailing,
    required this.child,
  });

  final String title;
  final String trailing;
  final Widget child;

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: StudioTheme.mono(
                  size: 10.5,
                  color: StudioTokens.textSecondary,
                ),
              ),
              Text(
                trailing,
                style: StudioTheme.mono(
                  size: 10.5,
                  color: StudioTokens.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
