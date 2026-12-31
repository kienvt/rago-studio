import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../app/widgets/markdown_document_view.dart';
import '../../core/daemon/studio_providers.dart';
import 'mobile_connection_lock_view.dart';
import 'mobile_notebooks_reader_view.dart';
import 'mobile_quick_capture_view.dart';

enum _MobileOverlay { none, quickCapture, connectionLock }

/// Apple iOS 26 Liquid Glass Mobile Companion Shell (`390×844` Portrait):
/// - Luminous Ambient Mesh Backdrop (Light & Dark adaptive)
/// - Translucent Frosted Glass Top Bar + Tailscale live pill
/// - Live Chat Stream + Floating Liquid Glass Composer Capsule + Frosted Citation Sheet
/// - Detached Floating iOS 26 Liquid Glass Bottom Tab Pill (`Trò chuyện | Sổ tay | Phê duyệt`)
class MobileCompanionShell extends ConsumerStatefulWidget {
  const MobileCompanionShell({super.key, this.onExitPreview});

  final VoidCallback? onExitPreview;

  @override
  ConsumerState<MobileCompanionShell> createState() =>
      _MobileCompanionShellState();
}

class _MobileCompanionShellState extends ConsumerState<MobileCompanionShell> {
  int _tabIndex = 0; // 0: Trò chuyện | 1: Sổ tay | 2: Phê duyệt
  _MobileOverlay _overlay = _MobileOverlay.none;
  bool _showCitationSheet = false;
  final _chatCtrl = TextEditingController();
  final _chatScrollCtrl = ScrollController();

  @override
  void dispose() {
    _chatCtrl.dispose();
    _chatScrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendMobilePrompt() async {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    _chatCtrl.clear();
    await ref.read(studioProvider.notifier).sendPrompt(text);
    if (_chatScrollCtrl.hasClients) {
      _chatScrollCtrl.jumpTo(_chatScrollCtrl.position.maxScrollExtent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final ctrl = ref.read(studioProvider.notifier);
    final g = GlassPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidGlassBackdrop(
        lowPowerMode: s.lowPowerMode,
        child: SafeArea(
          child: Stack(
            children: [
              // Full-bleed scrollable content flowing BEHIND floating Top Bar & Bottom Glass Pill
              Positioned.fill(
                child: Column(
                  children: [
                    const SizedBox(height: 60),
                    Expanded(
                      child: switch (_overlay) {
                        _MobileOverlay.quickCapture => MobileQuickCaptureView(
                            onBack: () => setState(
                              () => _overlay = _MobileOverlay.none,
                            ),
                          ),
                        _MobileOverlay.connectionLock =>
                          MobileConnectionLockView(
                            onBack: () => setState(
                              () => _overlay = _MobileOverlay.none,
                            ),
                          ),
                        _MobileOverlay.none => _tabIndex == 0
                            ? _buildChatTab(s, ctrl, g)
                            : _tabIndex == 1
                                ? MobileNotebooksReaderView(
                                    onOpenQuickCapture: () => setState(
                                      () => _overlay =
                                          _MobileOverlay.quickCapture,
                                    ),
                                    onOpenSecurityLock: () => setState(
                                      () => _overlay =
                                          _MobileOverlay.connectionLock,
                                    ),
                                    onAskAgentAboutChunk: (prompt) {
                                      _chatCtrl.text = prompt;
                                      setState(() {
                                        _overlay = _MobileOverlay.none;
                                        _tabIndex = 0;
                                      });
                                    },
                                  )
                                : _buildApprovalsTab(s, ctrl, g),
                      },
                    ),
                  ],
                ),
              ),

              // Floating Translucent Crystal Glass TopAppBar
              Positioned(
                top: 8,
                left: 12,
                right: 12,
                height: 46,
                child: LiquidGlassSurface(
                  borderRadius: 999,
                  blurSigma: 30,
                  lowPowerMode: s.lowPowerMode,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      const CivicShieldCrest(size: 20),
                      const SizedBox(width: 6),
                      ClassificationBadge(label: s.classification),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Center(
                          child: LiquidGlassPill(
                            onTap: () => setState(
                              () => _overlay = _MobileOverlay.connectionLock,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: StudioTokens.emerald,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    'Tailscale',
                                    overflow: TextOverflow.ellipsis,
                                    style: StudioTheme.mono(
                                      size: 11,
                                      color: g.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(
                          () => _overlay = _MobileOverlay.connectionLock,
                        ),
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.settings_rounded,
                            size: 18,
                            color: g.textSecondary,
                          ),
                        ),
                      ),
                      if (widget.onExitPreview != null) ...[
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: widget.onExitPreview,
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.desktop_mac_rounded,
                              size: 18,
                              color: g.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Detached Floating Apple iOS 26 Crystal Liquid Glass Bottom Tab Pill
              // (strong: false so chat & cards visibly refract underneath!)
              Positioned(
                left: 14,
                right: 14,
                bottom: 10,
                height: 64,
                child: LiquidGlassSurface(
                  borderRadius: 999,
                  blurSigma: 34,
                  strong: false,
                  lowPowerMode: s.lowPowerMode,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MobileGlassNavItem(
                          icon: Icons.chat_bubble_rounded,
                          label: 'Trò chuyện',
                          active:
                              _overlay == _MobileOverlay.none && _tabIndex == 0,
                          onTap: () => setState(() {
                            _overlay = _MobileOverlay.none;
                            _tabIndex = 0;
                          }),
                        ),
                      ),
                      Expanded(
                        child: _MobileGlassNavItem(
                          icon: Icons.menu_book_rounded,
                          label: 'Sổ tay',
                          active:
                              _overlay == _MobileOverlay.none && _tabIndex == 1,
                          onTap: () => setState(() {
                            _overlay = _MobileOverlay.none;
                            _tabIndex = 1;
                          }),
                        ),
                      ),
                      Expanded(
                        child: _MobileGlassNavItem(
                          icon: Icons.verified_user_rounded,
                          label: 'Phê duyệt',
                          active:
                              _overlay == _MobileOverlay.none && _tabIndex == 2,
                          badgeCount: s.pendingApprovals.length,
                          onTap: () => setState(() {
                            _overlay = _MobileOverlay.none;
                            _tabIndex = 2;
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatTab(StudioState s, StudioController ctrl, GlassPalette g) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _chatScrollCtrl,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            children: [
              for (final msg in s.messages) ...[
                if (msg.role == 'user')
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12, left: 32),
                      child: LiquidGlassSurface(
                        borderRadius: 18,
                        blurSigma: 16,
                        lowPowerMode: s.lowPowerMode,
                        tintColor: g.isDark
                            ? const Color(0xFF1A4E8A)
                            : const Color(0xFFDCEBFF),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        showShadow: false,
                        child: Text(
                          msg.text,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: g.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  )
                else ...[
                  if (msg.toolName != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: CivicHaloCard(
                        lowPowerMode: s.lowPowerMode,
                        borderRadius: 999,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.terminal_rounded,
                                size: 14,
                                color: g.activeAccentFg,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '${msg.toolName} • ${msg.toolDurationMs ?? 95}ms ✓',
                                  overflow: TextOverflow.ellipsis,
                                  style: StudioTheme.mono(
                                    size: 11,
                                    color: g.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: LiquidGlassSurface(
                      borderRadius: 18,
                      blurSigma: 18,
                      lowPowerMode: s.lowPowerMode,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (msg.text.isEmpty && msg.isStreaming)
                            Text(
                              'Đang tiếp nhận luồng AG-UI 1.0...',
                              style: TextStyle(
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                color: g.textMuted,
                              ),
                            )
                          else
                            MarkdownDocumentView(markdown: msg.text),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              InkWell(
                                onTap: () => setState(
                                  () => _showCitationSheet = !_showCitationSheet,
                                ),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.mobiBlue,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '[1] Xem trích dẫn',
                                    style: StudioTheme.mono(
                                      size: 10.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SovereignBreathingCrest(
                                size: 16,
                                outlined: false,
                                lowPowerMode: s.lowPowerMode,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),

        // Frosted Glass Citation Bottom Sheet
        if (_showCitationSheet)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: LiquidGlassSurface(
              borderRadius: 22,
              blurSigma: 26,
              strong: true,
              lowPowerMode: s.lowPowerMode,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: g.divider,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Trích dẫn nguồn [1]',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: g.textPrimary,
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _showCitationSheet = false),
                        borderRadius: BorderRadius.circular(999),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: g.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Nghi_dinh_BVDLCN_2025.pdf • Trang 14 • "Chương III › Điều 24"',
                    style: StudioTheme.mono(size: 10.5, color: g.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: LiquidGlassPill(
                          active: s.showMaskedSource,
                          onTap: () => ctrl.setShowMaskedSource(true),
                          child: Center(
                            child: Text(
                              'Bản đã che (Agent)',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: s.showMaskedSource
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: s.showMaskedSource
                                    ? g.activeAccentFg
                                    : g.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: LiquidGlassPill(
                          active: !s.showMaskedSource,
                          onTap: () => ctrl.setShowMaskedSource(false),
                          child: Center(
                            child: Text(
                              'Bản gốc cục bộ',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: !s.showMaskedSource
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: !s.showMaskedSource
                                    ? g.activeAccentFg
                                    : g.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: g.glassSubtleTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: g.divider),
                    ),
                    child: Text(
                      s.showMaskedSource
                          ? 'Hồ sơ thẩm định đối với ông <PERSON_1> (CCCD <CCCD_1>) bắt buộc lưu trữ nhật ký đối chiếu trong tối thiểu 24 tháng.'
                          : 'Hồ sơ thẩm định đối với ông Nguyễn Văn A (CCCD 001095012345) bắt buộc lưu trữ nhật ký đối chiếu trong tối thiểu 24 tháng.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: g.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Floating Apple iOS 26 Crystal Liquid Glass Chat Composer Pill
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 84),
          child: LiquidGlassSurface(
            borderRadius: 26,
            blurSigma: 30,
            strong: false,
            lowPowerMode: s.lowPowerMode,
            padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => setState(
                    () => _overlay = _MobileOverlay.quickCapture,
                  ),
                  icon: Icon(
                    Icons.add_circle_outline_rounded,
                    size: 20,
                    color: g.textSecondary,
                  ),
                  tooltip: 'Chụp & Nạp tài liệu OCR (23)',
                  visualDensity: VisualDensity.compact,
                ),
                Expanded(
                  child: TextField(
                    controller: _chatCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMobilePrompt(),
                    style: TextStyle(fontSize: 13.5, color: g.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Nhập câu hỏi (tự động che PII)...',
                      hintStyle: TextStyle(fontSize: 13, color: g.textMuted),
                      filled: false,
                      hoverColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 34,
                  height: 34,
                  child: FilledButton(
                    onPressed: s.isSending ? null : _sendMobilePrompt,
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                    ),
                    child: s.isSending
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.arrow_upward, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalsTab(
    StudioState s,
    StudioController ctrl,
    GlassPalette g,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 92),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Phê duyệt Bảo mật',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: g.textPrimary,
                    ),
                  ),
                  Text(
                    'Hàng đợi kiểm soát HITL từ máy trạm',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: g.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            LiquidGlassPill(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              child: Text(
                'LIVE',
                style: StudioTheme.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: StudioTokens.emerald,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (s.pendingApprovals.isEmpty)
          LiquidGlassSurface(
            borderRadius: 18,
            lowPowerMode: s.lowPowerMode,
            padding: const EdgeInsets.all(22),
            child: Center(
              child: Text(
                'Không còn yêu cầu phê duyệt nào đang chờ.',
                style: TextStyle(color: g.textSecondary),
              ),
            ),
          ),
        for (final apr in s.pendingApprovals) ...[
          CivicHaloCard(
            lowPowerMode: s.lowPowerMode,
            borderRadius: 18,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CivicShieldCrest(size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          apr.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: g.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${apr.agentId} • Surface Go 2 • ${apr.toolName}',
                    style: StudioTheme.mono(size: 11, color: g.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  if (apr.commandPreview != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: StudioTokens.terminalBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        apr.commandPreview!,
                        style: StudioTheme.mono(
                          size: 11.5,
                          color: StudioTokens.terminalFg,
                        ),
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: g.glassSubtleTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: g.divider),
                      ),
                      child: Text(
                        apr.summary,
                        style: StudioTheme.mono(size: 11.5, color: g.textPrimary),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: g.isDark
                          ? const Color(0x33D97706)
                          : StudioTokens.amberSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: StudioTokens.amber.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      apr.policyNotice,
                      style: TextStyle(
                        fontSize: 12,
                        color: g.isDark
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFF832700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => ctrl.decideApproval(
                            apr.id,
                            'deny',
                            decidedBy: 'mobile',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: StudioTokens.civicRed,
                            side: const BorderSide(
                              color: StudioTokens.civicRed,
                            ),
                          ),
                          child: const Text('Từ chối'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => ctrl.decideApproval(
                            apr.id,
                            'allow_once',
                            decidedBy: 'mobile',
                          ),
                          child: const Text('Cho phép 1 lần'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _MobileGlassNavItem extends StatelessWidget {
  const _MobileGlassNavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          gradient: active
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [g.activeLensTop, g.activeLensBottom],
                )
              : null,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? g.rimBorder : Colors.transparent,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: g.shadowColor.withValues(alpha: 0.16),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  size: 19,
                  color: active ? g.activeAccentFg : g.textSecondary,
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -8,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: StudioTokens.civicRed,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? g.activeAccentFg : g.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
