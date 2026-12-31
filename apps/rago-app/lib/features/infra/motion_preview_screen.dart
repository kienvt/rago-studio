import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/layout/studio_desktop_shell.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/studio_providers.dart';

/// Live 60fps Showcase matching all 6 cards of `design/stitch/motion-preview.html`
/// Hosted inside persistent `StudioDesktopShell` under `Hệ thống`.
class MotionPreviewScreen extends ConsumerStatefulWidget {
  const MotionPreviewScreen({
    super.key,
    required this.onNavigate,
  });

  final ValueChanged<StudioRoute> onNavigate;

  @override
  ConsumerState<MotionPreviewScreen> createState() =>
      _MotionPreviewScreenState();
}

class _MotionPreviewScreenState extends ConsumerState<MotionPreviewScreen> {
  RevealPhase _phase = RevealPhase.loading;
  int _streamSeed = 0;
  bool _piiMasked = true;
  double _progress = 0.72;
  int _toolTenths = 4;

  final List<Timer> _timers = [];

  static const _sampleStreamText =
      'Theo quy định tại Điều 18 Nghị định 142/2026, hệ thống trí tuệ nhân tạo rủi ro cao phải thiết lập cơ chế giám sát con người (HITL) trước khi ban hành quyết định hành chính [1] và lưu vết nhật ký kiểm toán không thể chối bỏ tối thiểu 24 tháng [2].';

  @override
  void initState() {
    super.initState();
    _replayReveal();
    _timers.add(
      Timer.periodic(const Duration(milliseconds: 350), (_) {
        if (!mounted) return;
        setState(() {
          _toolTenths = _toolTenths >= 28 ? 1 : _toolTenths + 1;
          _progress = _progress >= 0.96 ? 0.45 : _progress + 0.02;
        });
      }),
    );
  }

  void _replayReveal() {
    setState(() => _phase = RevealPhase.loading);
    _timers.add(
      Timer(const Duration(milliseconds: 2200), () {
        if (mounted) setState(() => _phase = RevealPhase.emerging);
      }),
    );
    _timers.add(
      Timer(const Duration(milliseconds: 4000), () {
        if (mounted) setState(() => _phase = RevealPhase.ready);
      }),
    );
  }

  void _replayAll() {
    _replayReveal();
    setState(() => _streamSeed++);
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final low = s.lowPowerMode;

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          SystemInfraTabBar(
            activeRoute: StudioRoute.motionPreview,
            onNavigate: widget.onNavigate,
          ),
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Row(
              children: [
                SovereignBreathingCrest(size: 18, lowPowerMode: low),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Hiệu ứng Loé sáng Dần — Sắc Xanh MobiFone • Đỏ Son • Vàng Sao (60fps)',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
                FilledButton(
                  onPressed: _replayAll,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('Phát lại tất cả'),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      // 1. Aurora De-blur Reveal
                      _MotionCard(
                        title:
                            '1. Loé sáng Dần & Kết tinh Nội dung (Aurora De-blur)',
                        tag: 'Xanh • Đỏ • Vàng Sao',
                        footerLeft: switch (_phase) {
                          RevealPhase.loading =>
                            'Giai đoạn 1/3: Ánh Xanh – Đỏ Son – Vàng Sao loé mờ',
                          RevealPhase.emerging =>
                            'Giai đoạn 2/3: Màn sương tan dần (De-blur Emerging)',
                          RevealPhase.ready =>
                            'Giai đoạn 3/3: Hiển thị sắc nét hoàn chỉnh',
                        },
                        footerAction: OutlinedButton(
                          onPressed: _replayReveal,
                          child: const Text('Chạy lại hiệu ứng'),
                        ),
                        child: SizedBox(
                          height: 180,
                          child: AuroraDeblurReveal(
                            phase: _phase,
                            lowPowerMode: low,
                            badgeText: _phase == RevealPhase.loading
                                ? 'Đang loé sáng & khởi tạo cấu trúc...'
                                : 'Đang kết tinh chi tiết rõ nét...',
                            child: Container(
                              color: Colors.white,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Biểu đồ Tổng hợp Tiến độ Đề án 06 — Quý I/2026',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      ClassificationBadge(label: 'CÔNG KHAI'),
                                    ],
                                  ),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      for (final bar in const [
                                        (0.50, StudioTokens.mobiBlue),
                                        (0.70, StudioTokens.mobiBlue),
                                        (0.86, StudioTokens.civicRed),
                                        (0.95, StudioTokens.starGold),
                                        (0.74, StudioTokens.mobiBlue),
                                        (0.88, StudioTokens.civicRed),
                                      ])
                                        Expanded(
                                          child: Container(
                                            height: 68 * bar.$1,
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: bar.$2,
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                top: Radius.circular(5),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      for (final m in const [
                                        'T1',
                                        'T2',
                                        'T3',
                                        'T4',
                                        'T5',
                                        'T6',
                                      ])
                                        Text(
                                          m,
                                          style: StudioTheme.mono(
                                            size: 11,
                                            color: StudioTokens.textMuted,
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

                      // 2. Luminous Token Bloom
                      _MotionCard(
                        title:
                            '2. Sinh chữ Loé sáng Dần (Luminous Token Bloom)',
                        tag: 'Egress SSE',
                        footerLeft: 'Đang sinh chữ • 56 token/giây • agy acp',
                        footerAction: OutlinedButton(
                          onPressed: () => setState(() => _streamSeed++),
                          child: const Text('Phát lại luồng chữ'),
                        ),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 150),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: StudioTokens.glassSubtle(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: StudioTokens.glassBorder(context),
                            ),
                          ),
                          child: LuminousTokenBloomText(
                            text: _sampleStreamText,
                            replaySeed: _streamSeed,
                            lowPowerMode: low,
                          ),
                        ),
                      ),

                      // 3. Rotating Border Halo
                      _MotionCard(
                        title:
                            '3. Thẻ Tác vụ Đang chạy (Viền Xanh – Đỏ – Vàng Sao)',
                        tag: 'MCP / ACP',
                        footerLeft:
                            'Viền sáng Xanh – Đỏ – Vàng Sao xoay mượt khi chạy',
                        child: Column(
                          children: [
                            LuminousRotatingHaloCard(
                              lowPowerMode: low,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            LuminousSpinnerRing(
                                              lowPowerMode: low,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'mcp: search_knowledge',
                                              style: StudioTheme.mono(
                                                size: 12,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          'Đang truy vấn • ${(_toolTenths / 10).toStringAsFixed(1)}s',
                                          style: StudioTheme.mono(
                                            size: 11,
                                            color: StudioTokens.mobiBlue,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'query: "Điều 18 giám sát con người Nghị định 142" • FTS5+Vec',
                                      style: StudioTheme.mono(
                                        size: 11,
                                        color: StudioTokens.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: StudioTokens.glassSubtle(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: StudioTokens.glassBorder(context),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'acp: fs/read_text_file',
                                      overflow: TextOverflow.ellipsis,
                                      style: StudioTheme.mono(
                                        size: 12,
                                        color: StudioTokens.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Đang xếp hàng PolicyGate...',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: StudioTokens.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 4. Thinking Sovereign Shimmer
                      _MotionCard(
                        title:
                            '4. Đang suy luận & Lập kế hoạch (Sovereign Shimmer)',
                        tag: 'Thinking',
                        footerLeft: 'agent_thought_chunk • 2,4s',
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FBFF),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: const Color(0xFFE2E8F4)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  SovereignBreathingCrest(
                                    size: 16,
                                    lowPowerMode: low,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: SovereignShimmerText(
                                      'Đang đối chiếu Kho tri thức cục bộ & kiểm tra điều kiện pháp lý...',
                                      lowPowerMode: low,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                '✓  1. Ẩn danh 2 trường PII cục bộ (12ms)',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: StudioTokens.emerald,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  LuminousSpinnerRing(
                                    size: 13,
                                    lowPowerMode: low,
                                  ),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      '2. Truy vấn ngữ nghĩa FTS5 + sqlite-vec...',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: StudioTokens.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                '○  3. Tổng hợp căn cứ kèm trích dẫn [1] [2]',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: StudioTokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 5. Frosted Pearl Skeleton
                      _MotionCard(
                        title:
                            '5. Khung tải Loé sáng Ngọc trai (Frosted Skeleton)',
                        tag: 'Citation Drawer',
                        footerLeft:
                            'Vầng Xanh – Đỏ Son – Vàng Sao dịu trôi dưới lớp sương mờ',
                        child: FrostedPearlSkeleton(
                          lowPowerMode: low,
                          title: '[2] Đang tải trích dẫn liên quan...',
                        ),
                      ),

                      // 6. Luminous Progress & PII Bloom Sweep
                      _MotionCard(
                        title: '6. Tiến trình Loé sáng & Quét Ẩn danh PII',
                        tag: 'Pipeline & DLP',
                        footerLeft:
                            'Kho PII cục bộ • 0 byte thô thoát ra ngoài',
                        footerAction: OutlinedButton(
                          onPressed: () =>
                              setState(() => _piiMasked = !_piiMasked),
                          child: const Text('Đổi xem Gốc / Đã che'),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Nghi_dinh_142_2026.pdf (28 trang)',
                                    overflow: TextOverflow.ellipsis,
                                    style: StudioTheme.mono(
                                      size: 12,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${(_progress * 100).round()}% • Đang tạo vector',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: StudioTokens.mobiBlue,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            LuminousProgressBar(
                              value: _progress,
                              lowPowerMode: low,
                            ),
                            const SizedBox(height: 12),
                            PiiBloomWaveContainer(
                              lowPowerMode: low,
                              child: Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text('Hồ sơ công dân'),
                                  PiiTokenPill(
                                    displayText: _piiMasked
                                        ? '<PERSON_1>'
                                        : 'Nguyễn Văn A',
                                  ),
                                  const Text('(CCCD'),
                                  PiiTokenPill(
                                    displayText: _piiMasked
                                        ? '<CCCD_1>'
                                        : '001095012345',
                                  ),
                                  const Text(
                                    ') đã được lớp sáng bảo vệ che cục bộ trước khi gửi.',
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MotionCard extends StatelessWidget {
  const _MotionCard({
    required this.title,
    required this.tag,
    required this.footerLeft,
    required this.child,
    this.footerAction,
  });

  final String title;
  final String tag;
  final String footerLeft;
  final Widget child;
  final Widget? footerAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 580,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StudioTokens.glassSurface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StudioTokens.glassBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: StudioTokens.mobiBlueSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: StudioTokens.mobiBlue,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: StudioTokens.bgSubtle),
          child,
          const Divider(height: 20, color: StudioTokens.bgSubtle),
          Row(
            children: [
              Expanded(
                child: Text(
                  footerLeft,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: StudioTokens.textMuted,
                  ),
                ),
              ),
              if (footerAction != null) ...[
                const SizedBox(width: 8),
                footerAction!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}
