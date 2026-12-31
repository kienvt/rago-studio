import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `07-split-multi-agent` — Parallel Side-by-Side 2-Agent Comparison
/// Synced 1:1 from Stitch `design/stitch/screens/07-split-multi-agent.html`.
class SplitMultiAgentScreen extends ConsumerStatefulWidget {
  const SplitMultiAgentScreen({
    super.key,
    required this.onCloseCompare,
  });

  final VoidCallback onCloseCompare;

  @override
  ConsumerState<SplitMultiAgentScreen> createState() =>
      _SplitMultiAgentScreenState();
}

class _SplitMultiAgentScreenState extends ConsumerState<SplitMultiAgentScreen> {
  String _leftAgent = 'agy acp';
  String _rightAgent = 'Qwen2.5-72B (On-Prem)';
  String? _selectedWinner;
  final _promptCtrl = TextEditingController();
  String _sharedPrompt =
      'Tóm tắt trách nhiệm báo cáo sự cố 72 giờ theo Luật AI 134/2025 cho trường hợp rò rỉ hồ sơ của <PERSON_1> và đề xuất quy trình xử lý nội bộ.';

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  void _runBoth() {
    final text = _promptCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _sharedPrompt = text;
      _selectedWinner = null;
      _promptCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final isSecret =
        s.classification == 'MẬT' || s.classification == 'TỐI MẬT';

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          // Contextual sub-header (40px)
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
                  onPressed: widget.onCloseCompare,
                  icon: const Icon(Icons.arrow_back, size: 14),
                  label: const Text('Quay lại phiên chat'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: StudioTokens.mobiBlueSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Chế độ So sánh Song song (2 Agent)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: StudioTokens.mobiBlue,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: widget.onCloseCompare,
                  icon: const Icon(Icons.close, size: 14),
                  label: const Text('Đóng so sánh'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),

          // Shared Prompt Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: StudioTokens.mobiBlue,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'YÊU CẦU CHUNG GỬI ĐỒNG THỜI',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: StudioTokens.mobiBlue,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '14:32:08 • Phiên #AG-2026-07',
                      style: StudioTheme.mono(
                        size: 11,
                        color: StudioTokens.textMuted,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedWinner != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: StudioTokens.emeraldSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Đã chọn làm chuẩn: $_selectedWinner',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: StudioTokens.emerald,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      _sharedPrompt,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const PiiTokenPill(displayText: '<PERSON_1>'),
                  ],
                ),
              ],
            ),
          ),

          // Split 2-Pane Agent Comparison
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // LEFT AGENT PANE (Cloud ACP with PII Masking / Air-Gap Check)
                  Expanded(
                    child: _ComparePane(
                      selectedAgent: _leftAgent,
                      agentOptions: const [
                        'agy acp',
                        'claude-agent-acp',
                        'pi-acp',
                      ],
                      onAgentChanged: (v) => setState(() => _leftAgent = v),
                      routeLabel: isSecret
                          ? 'Bị Air-Gap chặn (MẬT)'
                          : 'Đám mây (đã ẩn danh PII)',
                      routeDanger: isSecret,
                      metricsLabel: isSecret ? '4 ms • 0 token' : '1.8 giây • 620 token',
                      toolTrace: isSecret
                          ? 'policygate: air_gap_lock -> DENY'
                          : 'mcp: search_knowledge • 110ms ✓',
                      winner: _selectedWinner == _leftAgent,
                      lowPowerMode: s.lowPowerMode,
                      onSelectWinner: () =>
                          setState(() => _selectedWinner = _leftAgent),
                      body: isSecret
                          ? const _AirGapBlockedCard()
                          : const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Căn cứ Điều 28 Luật AI 134/2025 về nghĩa vụ thông báo sự cố an toàn dữ liệu mức độ nghiêm trọng đối với hồ sơ công dân <PERSON_1>, đơn vị vận hành phải thực hiện quy trình 3 bước sau:',
                                  style: TextStyle(fontSize: 13.5, height: 1.5),
                                ),
                                SizedBox(height: 12),
                                _StepBlock(
                                  title: '1. Phát hiện & cô lập trong 2 giờ [1]',
                                  desc:
                                      'Thu hồi ngay khóa truy cập API liên quan, khóa tạm thời phiên làm việc của tài khoản nghi vấn và cô lập phân vùng dữ liệu chứa hồ sơ bị ảnh hưởng.',
                                ),
                                SizedBox(height: 10),
                                _StepBlock(
                                  title: '2. Lập biên bản sự cố & băm chứng cứ [2]',
                                  desc:
                                      'Trích xuất nhật ký truy cập từ SQLCipher, tạo mã băm toàn vẹn (BLAKE3 / SHA-256) cho tệp log và lập biên bản xác nhận phạm vi dữ liệu đã lộ.',
                                ),
                                SizedBox(height: 10),
                                _StepBlock(
                                  title: '3. Gửi báo cáo cơ quan quản lý trước hạn 72 giờ [1]',
                                  desc:
                                      'Nộp báo cáo sơ bộ kèm đánh giá rủi ro tới Cục An toàn Thông tin và thông báo tới chủ thể dữ liệu theo mẫu quy định.',
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // RIGHT AGENT PANE (On-Premise Air-Gap 100%)
                  Expanded(
                    child: _ComparePane(
                      selectedAgent: _rightAgent,
                      agentOptions: const [
                        'Qwen2.5-72B (On-Prem)',
                        'Llama-3.1-70B (vLLM Nội bộ)',
                        'rago:on-prem',
                      ],
                      onAgentChanged: (v) => setState(() => _rightAgent = v),
                      routeLabel: 'Nội bộ Air-Gap 100%',
                      routeDanger: false,
                      metricsLabel: '2.4 giây • 540 token',
                      toolTrace: 'mcp: search_knowledge • 95ms ✓',
                      winner: _selectedWinner == _rightAgent,
                      lowPowerMode: s.lowPowerMode,
                      onSelectWinner: () =>
                          setState(() => _selectedWinner = _rightAgent),
                      body: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Thực hiện quy định tại Khoản 2 Điều 28 Luật AI 134/2025, cơ quan chủ quản hệ thống có trách nhiệm báo cáo sự cố rò rỉ dữ liệu của <PERSON_1> trong thời hạn tối đa 72 giờ kể từ thời điểm phát hiện [1].',
                            style: TextStyle(fontSize: 13.5, height: 1.5),
                          ),
                          SizedBox(height: 12),
                          _StepBlock(
                            title: 'Mốc 0 – 2 giờ • Cô lập & Khóa phiên',
                            desc:
                                'Kích hoạt Remote Kill Switch cho các phiên ACP liên quan, xóa trắng MaskVault RAM và đóng băng phân vùng dữ liệu.',
                          ),
                          SizedBox(height: 10),
                          _StepBlock(
                            title: 'Mốc 2 – 24 giờ • Đánh giá tác động BVDLCN',
                            desc:
                                'Thống kê số lượng chủ thể dữ liệu bị ảnh hưởng theo Luật 91/2025/QH15 và xác minh chuỗi băm kiểm toán BLAKE3.',
                          ),
                          SizedBox(height: 10),
                          _StepBlock(
                            title: 'Mốc ≤ 72 giờ • Nộp báo cáo chính thức',
                            desc:
                                'Xuất Báo cáo Tuân thủ PDF có ký số kèm bảng đối chiếu biện pháp khắc phục gửi cơ quan chuyên trách.',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Synchronized Dual-Prompt Composer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                top: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promptCtrl,
                    onSubmitted: (_) => _runBoth(),
                    decoration: const InputDecoration(
                      hintText:
                          'Nhập yêu cầu mới để chạy đồng thời trên cả 2 Agent (tự động che PII)...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _runBoth,
                  icon: const Icon(Icons.bolt, size: 16),
                  label: const Text('Gửi đồng thời 2 Agent'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparePane extends StatelessWidget {
  const _ComparePane({
    required this.selectedAgent,
    required this.agentOptions,
    required this.onAgentChanged,
    required this.routeLabel,
    required this.routeDanger,
    required this.metricsLabel,
    required this.toolTrace,
    required this.winner,
    required this.lowPowerMode,
    required this.onSelectWinner,
    required this.body,
  });

  final String selectedAgent;
  final List<String> agentOptions;
  final ValueChanged<String> onAgentChanged;
  final String routeLabel;
  final bool routeDanger;
  final String metricsLabel;
  final String toolTrace;
  final bool winner;
  final bool lowPowerMode;
  final VoidCallback onSelectWinner;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      decoration: BoxDecoration(
        color: StudioTokens.glassSurface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: winner ? StudioTokens.mobiBlue : StudioTokens.borderDefault,
          width: winner ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pane Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: StudioTokens.glassSubtle(context),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedAgent,
                    isDense: true,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: StudioTokens.textPrimary,
                    ),
                    items: [
                      for (final a in agentOptions)
                        DropdownMenuItem(value: a, child: Text(a)),
                    ],
                    onChanged: (v) {
                      if (v != null) onAgentChanged(v);
                    },
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: routeDanger
                        ? StudioTokens.civicRedSoft
                        : StudioTokens.emeraldSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    routeLabel,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: routeDanger
                          ? StudioTokens.civicRed
                          : StudioTokens.emerald,
                    ),
                  ),
                ),
                Text(
                  metricsLabel,
                  style: StudioTheme.mono(
                    size: 11,
                    color: StudioTokens.textMuted,
                  ),
                ),
              ],
            ),
          ),

          // Tool Call Trace
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: StudioTokens.glassSubtle(context),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search,
                    size: 14,
                    color: StudioTokens.mobiBlue,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      toolTrace,
                      overflow: TextOverflow.ellipsis,
                      style: StudioTheme.mono(size: 11.5),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Response Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: body,
            ),
          ),

          // Footer actions
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton(
                  onPressed: routeDanger ? null : onSelectWinner,
                  style: FilledButton.styleFrom(
                    backgroundColor: winner
                        ? StudioTokens.emerald
                        : StudioTokens.mobiBlue,
                    minimumSize: const Size(0, 32),
                  ),
                  child: Text(
                    winner
                        ? '✓ Đã chọn làm chuẩn'
                        : 'Chọn câu trả lời này làm chuẩn',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.content_copy, size: 14),
                  label: const Text('Sao chép'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (winner) {
      return LuminousRotatingHaloCard(
        lowPowerMode: lowPowerMode,
        borderRadius: 10,
        child: inner,
      );
    }
    return inner;
  }
}

class _StepBlock extends StatelessWidget {
  const _StepBlock({required this.title, required this.desc});

  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: StudioTokens.glassSubtle(context),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: StudioTokens.glassBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: StudioTokens.mobiBlue,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: StudioTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AirGapBlockedCard extends StatelessWidget {
  const _AirGapBlockedCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StudioTokens.civicRedSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioTokens.civicRed.withValues(alpha: 0.4)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.gpp_bad, color: StudioTokens.civicRed, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'KHÓA CỨNG AIR-GAP ĐÃ CHẶN',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: StudioTokens.civicRed,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Dữ liệu phiên hiện tại ở mức MẬT. PolicyGate cấm tuyệt đối định tuyến tới Cloud ACP Agent. Vui lòng sử dụng cột phải (On-Premise Air-Gap LLM).',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }
}
