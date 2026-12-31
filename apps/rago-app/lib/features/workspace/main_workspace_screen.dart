import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `04-main-workspace` — Center Chat Stream + Contextual Right Drawer
/// Hosted inside persistent `StudioDesktopShell` (Top Bar + 5-section Left Rail).
class MainWorkspaceScreen extends ConsumerStatefulWidget {
  const MainWorkspaceScreen({
    super.key,
    required this.onOpenNewSession,
    required this.onOpenDiffReview,
    required this.onOpenSplitCompare,
    required this.onOpenTemplatesLibrary,
    required this.onOpenChunkInspector,
  });

  final VoidCallback onOpenNewSession;
  final VoidCallback onOpenDiffReview;
  final VoidCallback onOpenSplitCompare;
  final VoidCallback onOpenTemplatesLibrary;
  final VoidCallback onOpenChunkInspector;

  @override
  ConsumerState<MainWorkspaceScreen> createState() =>
      _MainWorkspaceScreenState();
}

class _MainWorkspaceScreenState extends ConsumerState<MainWorkspaceScreen> {
  final _composerCtrl = TextEditingController();
  bool _reasoningExpanded = true;
  bool _toolExpanded = false;
  int _rightTab = 0; // 0: Trích dẫn | 1: Mục lục | 2: Nhật ký bảo mật

  @override
  void initState() {
    super.initState();
    final draft = ref.read(studioProvider).composerDraft;
    if (draft.isNotEmpty) {
      _composerCtrl.text = draft;
    }
  }

  @override
  void dispose() {
    _composerCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _composerCtrl.text;
    if (text.trim().isEmpty) return;
    _composerCtrl.clear();
    ref.read(studioProvider.notifier).clearComposerDraft();
    await ref.read(studioProvider.notifier).sendPrompt(text);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final ctrl = ref.read(studioProvider.notifier);

    ref.listen<String>(
      studioProvider.select((st) => st.composerDraft),
      (prev, next) {
        if (next.isNotEmpty && _composerCtrl.text != next) {
          _composerCtrl.text = next;
        }
      },
    );

    final g = GlassPalette.of(context);
    return ColoredBox(
      color: Colors.transparent,
      child: Row(
        children: [
          // CENTER PANE — CONTEXTUAL SESSION BAR + AGENT CHAT STREAM + FLOATING GLASS COMPOSER
          Expanded(
            child: ColoredBox(
              color: Colors.transparent,
              child: Column(
                children: [
                  // Slim translucent Session Header (42px)
                  Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: g.glassSubtleTint,
                      border: Border(
                        bottom: BorderSide(color: g.divider),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 14,
                          color: g.activeAccentFg,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            s.activeSessionTitle,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: g.textPrimary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: widget.onOpenSplitCompare,
                          icon: const Icon(Icons.splitscreen_outlined, size: 14),
                          label: const Text('So sánh 2 Agent'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            textStyle: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: widget.onOpenTemplatesLibrary,
                          icon: const Icon(Icons.library_books_outlined, size: 14),
                          label: const Text('Mẫu công vụ'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            textStyle: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: widget.onOpenNewSession,
                          icon: const Icon(Icons.add, size: 14),
                          label: const Text('Phiên mới'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            textStyle: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 768),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final msg in s.messages) ...[
                                  if (msg.role == 'user')
                                    _UserBubble(
                                      text: msg.text,
                                      lowPowerMode: s.lowPowerMode,
                                    )
                                  else
                                    _AssistantTurn(
                                      entry: msg,
                                      lowPowerMode: s.lowPowerMode,
                                      reasoningExpanded:
                                                _reasoningExpanded,
                                            toolExpanded: _toolExpanded,
                                            selectedCitation:
                                                s.selectedCitation,
                                            onToggleReasoning: () => setState(
                                              () => _reasoningExpanded =
                                                  !_reasoningExpanded,
                                            ),
                                            onToggleTool: () => setState(
                                              () => _toolExpanded =
                                                  !_toolExpanded,
                                            ),
                                            onSelectCitation: (n) {
                                              ctrl.selectCitation(n);
                                              setState(() => _rightTab = 0);
                                            },
                                          ),
                                        const SizedBox(height: 18),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // FLOATING APPLE LIQUID GLASS COMPOSER (22px radius)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 768),
                              child: LiquidGlassSurface(
                                borderRadius: StudioTokens.radiusComposer,
                                blurSigma: 22,
                                strong: true,
                                lowPowerMode: s.lowPowerMode,
                                padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                                child: Column(
                                  children: [
                                    TextField(
                                      controller: _composerCtrl,
                                      minLines: 2,
                                      maxLines: 4,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: g.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        filled: false,
                                        hoverColor: Colors.transparent,
                                        focusColor: Colors.transparent,
                                        hintText:
                                            'Nhập yêu cầu, gõ / để chọn lệnh nhanh hoặc @ để đính kèm tài liệu...',
                                        hintStyle: TextStyle(
                                          fontSize: 13.5,
                                          color: g.textMuted,
                                        ),
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                      onSubmitted: (_) => _send(),
                                    ),
                                    Divider(
                                      height: 18,
                                      color: g.divider,
                                    ),
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            OutlinedButton.icon(
                                              onPressed: widget.onOpenDiffReview,
                                              icon: const Icon(
                                                Icons.difference_outlined,
                                                size: 15,
                                              ),
                                              label: const Text('Đối chiếu Diff'),
                                              style: OutlinedButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 6,
                                                ),
                                                minimumSize: const Size(0, 30),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              '/plan • /review',
                                              style: StudioTheme.mono(
                                                size: 11,
                                                color: StudioTokens.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _ModeSegmentedControl(
                                              activeMode: s.activeMode,
                                              onChanged: ctrl.setActiveMode,
                                            ),
                                            const SizedBox(width: 8),
                                            FilledButton(
                                              onPressed:
                                                  s.isSending ? null : _send,
                                              child: Text(
                                                s.isSending
                                                    ? 'Đang gửi...'
                                                    : 'Gửi',
                                              ),
                                            ),
                                          ],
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
                  ),
                ),

          // RIGHT DRAWER — CITATION & SECURITY INSPECTOR (320px)
          _RightInspectorDrawer(
            activeTab: _rightTab,
            selectedCitation: s.selectedCitation,
            showMaskedSource: s.showMaskedSource,
            lowPowerMode: s.lowPowerMode,
            onTabChanged: (t) => setState(() => _rightTab = t),
            onToggleSourceView: ctrl.setShowMaskedSource,
            onSelectCitation: ctrl.selectCitation,
            onOpenChunkInspector: widget.onOpenChunkInspector,
          ),
        ],
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text, required this.lowPowerMode});

  final String text;
  final bool lowPowerMode;

  @override
  Widget build(BuildContext context) {
    final hasSamplePii = text.contains('Nguyễn Văn A');
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: PiiBloomWaveContainer(
          lowPowerMode: lowPowerMode,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: hasSamplePii
              ? const Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 6,
                  children: [
                    Text('Kiểm tra điều kiện thẩm định hồ sơ công dân'),
                    PiiTokenPill(
                      displayText: 'Nguyễn Văn A',
                      maskedToken: '<PERSON_1>',
                    ),
                    Text('(CCCD'),
                    PiiTokenPill(
                      displayText: '001095012345',
                      maskedToken: '<CCCD_1>',
                    ),
                    Text(
                      ') theo Nghị định 142/2026 và đối chiếu các yêu cầu giám sát con người.',
                    ),
                  ],
                )
              : Text(
                  text,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: StudioTokens.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}

class _AssistantTurn extends StatelessWidget {
  const _AssistantTurn({
    required this.entry,
    required this.lowPowerMode,
    required this.reasoningExpanded,
    required this.toolExpanded,
    required this.selectedCitation,
    required this.onToggleReasoning,
    required this.onToggleTool,
    required this.onSelectCitation,
  });

  final ChatEntry entry;
  final bool lowPowerMode;
  final bool reasoningExpanded;
  final bool toolExpanded;
  final int selectedCitation;
  final VoidCallback onToggleReasoning;
  final VoidCallback onToggleTool;
  final ValueChanged<int> onSelectCitation;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entry.thinkingSteps.isNotEmpty) ...[
          Container(
            decoration: BoxDecoration(
              color: StudioTokens.glassSubtle(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: StudioTokens.glassBorder(context)),
            ),
            child: Column(
              children: [
                InkWell(
                  onTap: onToggleReasoning,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        SovereignBreathingCrest(
                          size: 18,
                          outlined: false,
                          lowPowerMode: lowPowerMode,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: SovereignShimmerText(
                            'Suy luận & Kế hoạch thực hiện',
                            lowPowerMode: lowPowerMode,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: StudioTokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: StudioTokens.emeraldSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${entry.thinkingSteps.length}/${entry.thinkingSteps.length} hoàn tất',
                            style: StudioTheme.mono(
                              size: 10.5,
                              color: StudioTokens.emerald,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          reasoningExpanded
                              ? Icons.expand_less
                              : Icons.expand_more,
                          size: 18,
                          color: StudioTokens.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (reasoningExpanded)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: StudioTokens.glassBorder(context)),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final step in entry.thinkingSteps)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  size: 15,
                                  color: StudioTokens.emerald,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    step,
                                    style: const TextStyle(fontSize: 13),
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
          const SizedBox(height: 12),
        ],
        if (entry.toolName != null) ...[
          CivicHaloCard(
            lowPowerMode: lowPowerMode,
            child: Column(
              children: [
                InkWell(
                  onTap: onToggleTool,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    child: Row(
                      children: [
                        LuminousSpinnerRing(
                          size: 15,
                          lowPowerMode: lowPowerMode,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          entry.toolName!,
                          style: StudioTheme.mono(
                            size: 12,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: StudioTokens.mobiBlueSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Hoàn tất • ${entry.toolDurationMs ?? 95}ms',
                            style: StudioTheme.mono(
                              size: 10.5,
                              color: StudioTokens.mobiBlue,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          toolExpanded ? Icons.expand_less : Icons.expand_more,
                          size: 18,
                          color: StudioTokens.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (toolExpanded)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: StudioTokens.glassSubtle(context),
                      border: Border(
                        top: BorderSide(color: StudioTokens.glassBorder(context)),
                      ),
                    ),
                    child: Text(
                      'query: "Nghị định 142/2026 giám sát con người HITL"\n'
                      'sources_matched: ["Nghi_dinh_142_2026_ND_CP.pdf", "Luat_BVDLCN_91_2025_QH15.pdf"]',
                      style: StudioTheme.mono(
                        size: 11,
                        color: StudioTokens.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            const Icon(Icons.smart_toy, size: 18, color: StudioTokens.mobiBlue),
            const SizedBox(width: 8),
            const Text(
              'GovAgent Studio',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: StudioTokens.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              entry.agentLabel ?? 'agy acp',
              style: StudioTheme.mono(size: 11, color: StudioTokens.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LuminousTokenBloomText(
          text: entry.text.isEmpty && entry.isStreaming
              ? 'Đang tiếp nhận luồng AG-UI 1.0...'
              : entry.text,
          isStreaming: entry.isStreaming,
          lowPowerMode: lowPowerMode,
          wordIntervalMs: 36,
          style: const TextStyle(
            fontSize: 14,
            height: 1.55,
            color: StudioTokens.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            SovereignBreathingCrest(
              size: 15,
              outlined: false,
              lowPowerMode: lowPowerMode,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: SovereignShimmerText(
                'Đang đối chiếu thêm quy định về lưu vết kiểm toán...',
                lowPowerMode: lowPowerMode,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _CitationChip(
              num: 1,
              active: selectedCitation == 1,
              onTap: () => onSelectCitation(1),
            ),
            const SizedBox(width: 6),
            _CitationChip(
              num: 2,
              active: selectedCitation == 2,
              onTap: () => onSelectCitation(2),
            ),
          ],
        ),
      ],
    );
  }
}

class _CitationChip extends StatelessWidget {
  const _CitationChip({
    required this.num,
    required this.active,
    required this.onTap,
  });

  final int num;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: active ? StudioTokens.mobiBlue : StudioTokens.mobiBlueSoft,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          '[$num]',
          style: StudioTheme.mono(
            size: 11,
            weight: FontWeight.w600,
            color: active ? Colors.white : StudioTokens.mobiBlue,
          ),
        ),
      ),
    );
  }
}

class _ModeSegmentedControl extends StatelessWidget {
  const _ModeSegmentedControl({
    required this.activeMode,
    required this.onChanged,
  });

  final String activeMode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const items = [
      ('ask', 'Hỏi'),
      ('plan', 'Lập kế hoạch'),
      ('code', 'Lập trình'),
    ];
    final g = GlassPalette.of(context);
    return LiquidGlassSurface(
      borderRadius: 999,
      blurSigma: 20,
      showShadow: false,
      padding: const EdgeInsets.all(3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (id, label) in items)
            InkWell(
              onTap: () => onChanged(id),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  gradient: activeMode == id
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [g.activeLensTop, g.activeLensBottom],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: activeMode == id ? g.rimBorder : Colors.transparent,
                  ),
                  boxShadow: activeMode == id
                      ? [
                          BoxShadow(
                            color: g.shadowColor.withValues(alpha: 0.14),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight:
                        activeMode == id ? FontWeight.w700 : FontWeight.w500,
                    color: activeMode == id
                        ? g.activeAccentFg
                        : g.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RightInspectorDrawer extends StatelessWidget {
  const _RightInspectorDrawer({
    required this.activeTab,
    required this.selectedCitation,
    required this.showMaskedSource,
    required this.lowPowerMode,
    required this.onTabChanged,
    required this.onToggleSourceView,
    required this.onSelectCitation,
    required this.onOpenChunkInspector,
  });

  final int activeTab;
  final int selectedCitation;
  final bool showMaskedSource;
  final bool lowPowerMode;
  final ValueChanged<int> onTabChanged;
  final ValueChanged<bool> onToggleSourceView;
  final ValueChanged<int> onSelectCitation;
  final VoidCallback onOpenChunkInspector;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: StudioTokens.desktopRightDrawerWidth,
      decoration: BoxDecoration(
        color: StudioTokens.glassSurface(context),
        border: Border(
          left: BorderSide(color: StudioTokens.glassBorder(context)),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: LiquidGlassSurface(
              borderRadius: 999,
              blurSigma: 22,
              lowPowerMode: lowPowerMode,
              showShadow: true,
              padding: const EdgeInsets.all(3),
              child: Row(
                children: [
                  _RightTabBtn(
                    label: 'Trích dẫn',
                    active: activeTab == 0,
                    onTap: () => onTabChanged(0),
                  ),
                  _RightTabBtn(
                    label: 'Mục lục',
                    active: activeTab == 1,
                    onTap: () => onTabChanged(1),
                  ),
                  _RightTabBtn(
                    label: 'Nhật ký',
                    active: activeTab == 2,
                    onTap: () => onTabChanged(2),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (activeTab == 0) ...[
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: StudioTokens.glassSubtle(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StudioTokens.glassBorder(context)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => onToggleSourceView(false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: !showMaskedSource
                                    ? StudioTokens.bgSurface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Bản gốc cục bộ',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: !showMaskedSource
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => onToggleSourceView(true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: showMaskedSource
                                    ? StudioTokens.bgSurface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Bản đã che gửi Agent',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: showMaskedSource
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: StudioTokens.glassSurface(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selectedCitation == 1
                            ? StudioTokens.mobiBlue
                            : StudioTokens.borderDefault,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _CitationChip(
                              num: 1,
                              active: true,
                              onTap: () => onSelectCitation(1),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Nghi_dinh_142_2026_ND_CP.pdf',
                                overflow: TextOverflow.ellipsis,
                                style: StudioTheme.mono(
                                  size: 11,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const ClassificationBadge(label: 'NỘI BỘ'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Chương II > Mục 3 > Điều 18',
                                overflow: TextOverflow.ellipsis,
                                style: StudioTheme.mono(
                                  size: 10.5,
                                  color: StudioTokens.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Trang 12',
                              style: StudioTheme.mono(
                                size: 10.5,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: StudioTokens.amberSoft,
                            border: Border(
                              left: BorderSide(
                                color: StudioTokens.amber,
                                width: 2.5,
                              ),
                            ),
                          ),
                          child: Text(
                            showMaskedSource
                                ? '"Điều 18. Hồ sơ của <PERSON_1> (CCCD <CCCD_1>) thuộc nhóm AI rủi ro cao bắt buộc giám sát con người (HITL)."'
                                : '"Điều 18. Hệ thống trí tuệ nhân tạo thuộc nhóm rủi ro cao bắt buộc thiết lập cơ chế giám sát trực tiếp của con người (Human-in-the-Loop) trước mọi quyết định hành chính."',
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.5,
                              color: StudioTokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: onOpenChunkInspector,
                            child: const Text('Mở trong Trình soi tài liệu'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => onSelectCitation(2),
                    child: FrostedPearlSkeleton(
                      lowPowerMode: lowPowerMode,
                      title: '[2] Đang tải trích dẫn liên quan (MCP)...',
                    ),
                  ),
                ] else if (activeTab == 1) ...[
                  const Text(
                    'Cấu trúc văn bản',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  const Text('Chương I: Quy định chung'),
                  const SizedBox(height: 6),
                  const Text(
                    'Chương II: Hệ thống AI rủi ro cao',
                    style: TextStyle(
                      color: StudioTokens.mobiBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 12, top: 4),
                    child: Text('Mục 3: Giám sát con người (Điều 18)'),
                  ),
                  const SizedBox(height: 6),
                  const Text('Chương III: Bảo vệ dữ liệu cá nhân'),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: StudioTokens.glassSubtle(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StudioTokens.glassBorder(context)),
                    ),
                    child: Text(
                      '[PII_MASK] 14:22:05\n'
                      'Đã thay thế Nguyễn Văn A → <PERSON_1>\n'
                      'Đã thay thế 001095012345 → <CCCD_1>',
                      style: StudioTheme.mono(
                        size: 11,
                        color: StudioTokens.piiViolet,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: StudioTokens.glassSubtle(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StudioTokens.glassBorder(context)),
                    ),
                    child: Text(
                      '[MCP_QUERY] 14:22:06\nTruy vấn cục bộ FTS5+Vec (120ms)',
                      style: StudioTheme.mono(
                        size: 11,
                        color: StudioTokens.emerald,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RightTabBtn extends StatelessWidget {
  const _RightTabBtn({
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
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          alignment: Alignment.center,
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
                      color: g.shadowColor.withValues(alpha: 0.14),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? g.activeAccentFg : g.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
