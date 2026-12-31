import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../app/widgets/markdown_document_view.dart';
import '../../core/daemon/studio_api_client.dart';
import '../../core/daemon/studio_providers.dart';
import '../security/hitl_permission_modal.dart';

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
    this.onOpenWorkspaceFiles,
    this.onOpenSkillsPlugins,
  });

  final VoidCallback onOpenNewSession;
  final VoidCallback onOpenDiffReview;
  final VoidCallback onOpenSplitCompare;
  final VoidCallback onOpenTemplatesLibrary;
  final VoidCallback onOpenChunkInspector;
  final VoidCallback? onOpenWorkspaceFiles;
  final VoidCallback? onOpenSkillsPlugins;

  @override
  ConsumerState<MainWorkspaceScreen> createState() =>
      _MainWorkspaceScreenState();
}

class _MainWorkspaceScreenState extends ConsumerState<MainWorkspaceScreen> {
  final _composerCtrl = TextEditingController();
  final _chatScrollCtrl = ScrollController();
  bool _reasoningExpanded = true;
  bool _toolExpanded = false;
  int _rightTab = 0; // 0: Trích dẫn | 1: Thư mục | 2: Nhật ký bảo mật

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
    _chatScrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollCtrl.hasClients) {
        _chatScrollCtrl.animateTo(
          _chatScrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _composerCtrl.text;
    if (text.trim().isEmpty) return;
    _composerCtrl.clear();
    ref.read(studioProvider.notifier).clearComposerDraft();
    _scrollToBottom();
    await ref.read(studioProvider.notifier).sendPrompt(text);
    _scrollToBottom();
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
                          child: Row(
                            children: [
                              Flexible(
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
                              if (s.workspaceRootPath.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Tooltip(
                                  message:
                                      'Thư mục WorkspaceJail / cwd: ${s.workspaceRootPath}',
                                  child: InkWell(
                                    onTap: () => setState(() => _rightTab = 1),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: g.glassSubtleTint,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: g.divider),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.folder_outlined,
                                            size: 12,
                                            color: g.activeAccentFg,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            s.workspaceRootPath
                                                .split('/')
                                                .where((p) => p.isNotEmpty)
                                                .lastOrNull ??
                                                s.workspaceRootPath,
                                            style: StudioTheme.mono(
                                              size: 10.5,
                                              color: g.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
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
                      controller: _chatScrollCtrl,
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
                                if (s.messages.isEmpty)
                                  _EmptyLiveWorkspaceCard(
                                    workspaceName: s.workspaceName,
                                    rootPath: s.workspaceRootPath,
                                    activeAgentId: s.activeAgentId,
                                    lowPowerMode: s.lowPowerMode,
                                    onQuickPrompt: (p) {
                                      _composerCtrl.text = p;
                                      _send();
                                    },
                                  )
                                else
                                  for (int i = 0; i < s.messages.length; i++) ...[
                                    if (s.messages[i].role == 'user')
                                      _UserBubble(
                                        text: s.messages[i].text,
                                        isActive: s.isSending &&
                                            (i == s.messages.length - 1 ||
                                                (i == s.messages.length - 2 &&
                                                    s.messages[i + 1]
                                                        .isStreaming)),
                                        lowPowerMode: s.lowPowerMode,
                                      )
                                    else
                                      _AssistantTurn(
                                        entry: s.messages[i],
                                        lowPowerMode: s.lowPowerMode,
                                        reasoningExpanded: _reasoningExpanded,
                                        toolExpanded: _toolExpanded,
                                        selectedCitation: s.selectedCitation,
                                        onToggleReasoning: () => setState(
                                          () => _reasoningExpanded =
                                              !_reasoningExpanded,
                                        ),
                                        onToggleTool: () => setState(
                                          () => _toolExpanded = !_toolExpanded,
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

                        // INLINE LIVE HITL APPROVAL BANNER (surfaces immediately when agy acp requests permission!)
                        if (s.pendingApprovals.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 768),
                                child: _InlineHitlApprovalBanner(
                                  approval: s.pendingApprovals.first,
                                  totalPending: s.pendingApprovals.length,
                                  lowPowerMode: s.lowPowerMode,
                                  onAllowOnce: () => ctrl.decideApproval(
                                    s.pendingApprovals.first.id,
                                    'allow_once',
                                  ),
                                  onAllowSession: () => ctrl.decideApproval(
                                    s.pendingApprovals.first.id,
                                    'allow_session',
                                  ),
                                  onDeny: () => ctrl.decideApproval(
                                    s.pendingApprovals.first.id,
                                    'deny',
                                  ),
                                  onInspect: () {
                                    showDialog<void>(
                                      context: context,
                                      barrierColor: const Color(0x66070C18),
                                      builder: (_) => HitlPermissionModal(
                                        approval: s.pendingApprovals.first,
                                        classification: s.classification,
                                      ),
                                    );
                                  },
                                ),
                              ),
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
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            _PermissionModeSelector(
                                              value: s.permissionMode,
                                              onChanged: (m) =>
                                                  ctrl.setPermissionMode(m),
                                            ),
                                            if (s.agentOptions != null &&
                                                s.agentOptions!.models
                                                    .isNotEmpty)
                                              _RuntimeOptionDropdown(
                                                icon: Icons.memory_rounded,
                                                value: s.selectedModelId.isEmpty
                                                    ? s.agentOptions!
                                                        .currentModel
                                                    : s.selectedModelId,
                                                options:
                                                    s.agentOptions!.models,
                                                onChanged:
                                                    ctrl.setSelectedModel,
                                              ),
                                            if (s.agentOptions != null &&
                                                s.agentOptions!.thoughtLevels
                                                    .isNotEmpty)
                                              _RuntimeOptionDropdown(
                                                icon:
                                                    Icons.psychology_outlined,
                                                value: s.selectedThoughtLevel
                                                        .isEmpty
                                                    ? s.agentOptions!
                                                        .currentThoughtLevel
                                                    : s.selectedThoughtLevel,
                                                options: s.agentOptions!
                                                    .thoughtLevels,
                                                onChanged: ctrl
                                                    .setSelectedThoughtLevel,
                                              ),
                                            if (widget.onOpenSkillsPlugins !=
                                                null)
                                              InkWell(
                                                onTap:
                                                    widget.onOpenSkillsPlugins,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: g.glassSubtleTint,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                    border: Border.all(
                                                      color: g.divider,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .auto_awesome_outlined,
                                                        size: 13,
                                                        color:
                                                            g.activeAccentFg,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        'Skills (${s.skills.where((e) => e.enabled).length})',
                                                        style: StudioTheme.mono(
                                                          size: 10.5,
                                                          color:
                                                              g.textSecondary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            OutlinedButton.icon(
                                              onPressed:
                                                  widget.onOpenDiffReview,
                                              icon: const Icon(
                                                Icons.difference_outlined,
                                                size: 14,
                                              ),
                                              label: const Text('Diff'),
                                              style: OutlinedButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 9,
                                                  vertical: 4,
                                                ),
                                                minimumSize: const Size(0, 28),
                                                textStyle: const TextStyle(
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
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

          // RIGHT DRAWER — CITATION, WORKSPACE FOLDER & SECURITY INSPECTOR (320px)
          _RightInspectorDrawer(
            activeTab: _rightTab,
            selectedCitation: s.selectedCitation,
            showMaskedSource: s.showMaskedSource,
            lowPowerMode: s.lowPowerMode,
            workspaceRootPath: s.workspaceRootPath,
            workspaceFiles: s.workspaceFiles,
            parentBrowsePath: s.parentBrowsePath,
            daemonConnected: s.daemonConnected,
            activeAgentId: s.activeAgentId,
            piiMaskedCount: s.piiMaskedCount,
            messages: s.messages,
            onRefreshFiles: () => ctrl.refreshWorkspaceFiles(),
            onBrowseDir: (rel) => ctrl.refreshWorkspaceFiles(path: rel),
            onOpenFile: (rel) {
              ctrl.openWorkspaceFile(rel);
              widget.onOpenWorkspaceFiles?.call();
            },
            onOpenFullBrowser: widget.onOpenWorkspaceFiles,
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

class _InlineHitlApprovalBanner extends StatelessWidget {
  const _InlineHitlApprovalBanner({
    required this.approval,
    required this.totalPending,
    required this.lowPowerMode,
    required this.onAllowOnce,
    required this.onAllowSession,
    required this.onDeny,
    required this.onInspect,
  });

  final PendingApprovalModel approval;
  final int totalPending;
  final bool lowPowerMode;
  final VoidCallback onAllowOnce;
  final VoidCallback onAllowSession;
  final VoidCallback onDeny;
  final VoidCallback onInspect;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return CivicHaloCard(
      lowPowerMode: lowPowerMode,
      borderRadius: 16,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.gpp_maybe_rounded,
                  size: 18,
                  color: StudioTokens.amber,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Agent "${approval.agentId}" đang chờ bạn phê duyệt thao tác (HITL)${totalPending > 1 ? " (+${totalPending - 1})" : ""}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: g.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onInspect,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    textStyle: const TextStyle(fontSize: 11.5),
                  ),
                  child: const Text('Chi tiết'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: StudioTokens.terminalBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                approval.commandPreview ?? approval.summary,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: StudioTheme.mono(
                  size: 11,
                  color: StudioTokens.terminalFg,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: onDeny,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: StudioTokens.civicRed,
                    side: const BorderSide(color: StudioTokens.civicRed),
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('Từ chối', style: TextStyle(fontSize: 11.5)),
                ),
                OutlinedButton(
                  onPressed: onAllowSession,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text(
                    'Luôn cho phép phiên này',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
                FilledButton.icon(
                  onPressed: onAllowOnce,
                  icon: const Icon(Icons.check_rounded, size: 14),
                  label: const Text(
                    'Cho phép 1 lần',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: StudioTokens.emerald,
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLiveWorkspaceCard extends StatelessWidget {
  const _EmptyLiveWorkspaceCard({
    required this.workspaceName,
    required this.rootPath,
    required this.activeAgentId,
    required this.lowPowerMode,
    required this.onQuickPrompt,
  });

  final String workspaceName;
  final String rootPath;
  final String activeAgentId;
  final bool lowPowerMode;
  final ValueChanged<String> onQuickPrompt;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    const starters = [
      'Tóm tắt cấu trúc dự án trong thư mục hiện tại giúp tôi',
      'Liệt kê các tệp tài liệu Markdown và mục đích của chúng',
      'Kiểm tra cấu hình bảo mật và các điểm cần lưu ý trong repo',
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: LiquidGlassSurface(
        borderRadius: 20,
        blurSigma: 22,
        lowPowerMode: lowPowerMode,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CivicShieldCrest(size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    workspaceName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: g.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: StudioTokens.emeraldSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Đã kết nối • $activeAgentId',
                    style: StudioTheme.mono(
                      size: 10.5,
                      weight: FontWeight.w600,
                      color: StudioTokens.emerald,
                    ),
                  ),
                ),
              ],
            ),
            if (rootPath.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Thư mục gắn kết (WorkspaceJail): $rootPath',
                style: StudioTheme.mono(
                  size: 11.5,
                  color: g.activeAccentFg,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Phiên làm việc sạch — chọn gợi ý nhanh hoặc nhập câu hỏi bên dưới:',
              style: TextStyle(fontSize: 12.5, color: g.textSecondary),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final prompt in starters)
                  ActionChip(
                    avatar: const Icon(Icons.auto_awesome, size: 14),
                    label: Text(prompt, style: const TextStyle(fontSize: 12)),
                    onPressed: () => onQuickPrompt(prompt),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({
    required this.text,
    required this.lowPowerMode,
    this.isActive = false,
  });

  final String text;
  final bool lowPowerMode;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    final hasSamplePii = text.contains('Nguyễn Văn A');
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: PiiBloomWaveContainer(
          active: isActive,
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
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: g.textPrimary,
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
    final g = GlassPalette.of(context);
    final isToolRunning = !entry.toolCompleted && entry.isStreaming;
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
                        if (entry.isStreaming)
                          SovereignBreathingCrest(
                            size: 18,
                            outlined: false,
                            lowPowerMode: lowPowerMode,
                          )
                        else
                          const Icon(
                            Icons.psychology_alt_rounded,
                            size: 18,
                            color: StudioTokens.emerald,
                          ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: entry.isStreaming
                              ? SovereignShimmerText(
                                  'Suy luận & Kế hoạch thực hiện',
                                  lowPowerMode: lowPowerMode,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: g.textPrimary,
                                  ),
                                )
                              : Text(
                                  'Suy luận & Kế hoạch thực hiện',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: g.textPrimary,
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
                            entry.isStreaming
                                ? '${entry.thinkingSteps.length} bước...'
                                : '${entry.thinkingSteps.length}/${entry.thinkingSteps.length} hoàn tất',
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
                          color: g.textSecondary,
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(
                                    Icons.check_circle,
                                    size: 14,
                                    color: StudioTokens.emerald,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    step,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.45,
                                      color: g.textSecondary,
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
          const SizedBox(height: 12),
        ],
        if (entry.toolName != null) ...[
          CivicHaloCard(
            active: isToolRunning,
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
                        if (isToolRunning)
                          LuminousSpinnerRing(
                            size: 15,
                            lowPowerMode: lowPowerMode,
                          )
                        else
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: StudioTokens.emerald,
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.toolName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: StudioTheme.mono(
                              size: 12,
                              weight: FontWeight.w600,
                              color: g.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isToolRunning
                                ? StudioTokens.mobiBlueSoft
                                : StudioTokens.emeraldSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isToolRunning
                                ? 'Đang chạy...'
                                : (entry.toolDurationMs != null
                                    ? 'Hoàn tất • ${entry.toolDurationMs}ms'
                                    : 'Hoàn tất'),
                            style: StudioTheme.mono(
                              size: 10.5,
                              color: isToolRunning
                                  ? StudioTokens.mobiBlue
                                  : StudioTokens.emerald,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          toolExpanded ? Icons.expand_less : Icons.expand_more,
                          size: 18,
                          color: g.textSecondary,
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
                      entry.toolOutput != null && entry.toolOutput!.isNotEmpty
                          ? 'tool: ${entry.toolName}\nresult: ${entry.toolOutput}'
                          : 'tool: ${entry.toolName}',
                      style: StudioTheme.mono(
                        size: 11,
                        color: g.textSecondary,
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
            Text(
              'GovAgent Studio',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: g.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                entry.agentLabel ?? 'agy acp',
                overflow: TextOverflow.ellipsis,
                style: StudioTheme.mono(size: 11, color: g.textMuted),
              ),
            ),
            if (entry.isStreaming) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: StudioTokens.mobiBlueSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Đang trả lời...',
                  style: StudioTheme.mono(
                    size: 10,
                    color: StudioTokens.mobiBlue,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (entry.text.isEmpty && entry.isStreaming)
          Text(
            'Đang tiếp nhận luồng AG-UI 1.0...',
            style: TextStyle(
              fontSize: 13.5,
              fontStyle: FontStyle.italic,
              color: g.textMuted,
            ),
          )
        else
          MarkdownDocumentView(markdown: entry.text),
        if (entry.isStreaming) ...[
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
                  'Đang tiếp nhận phản hồi từ ${entry.agentLabel ?? "Agent"}...',
                  lowPowerMode: lowPowerMode,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (entry.text.contains('[1]')) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              _CitationChip(
                num: 1,
                active: selectedCitation == 1,
                onTap: () => onSelectCitation(1),
              ),
              if (entry.text.contains('[2]')) ...[
                const SizedBox(width: 6),
                _CitationChip(
                  num: 2,
                  active: selectedCitation == 2,
                  onTap: () => onSelectCitation(2),
                ),
              ],
            ],
          ),
        ],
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

class _PermissionModeSelector extends StatelessWidget {
  const _PermissionModeSelector({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color) = switch (value) {
      'plan' => ('Chỉ đọc (Plan)', Icons.visibility_outlined, StudioTokens.piiViolet),
      'accept_edits' => ('Tự duyệt file', Icons.edit_note_rounded, StudioTokens.emerald),
      'auto' => ('Tự động (Auto)', Icons.bolt_rounded, StudioTokens.amber),
      _ => ('Hỏi duyệt HITL', Icons.shield_outlined, StudioTokens.mobiBlue),
    };
    return PopupMenuButton<String>(
      tooltip: 'Chế độ phân quyền thực thi (Permission Mode)',
      onSelected: onChanged,
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'default',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.shield_outlined, size: 18, color: StudioTokens.mobiBlue),
            title: Text('Hỏi duyệt HITL (Mặc định)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            subtitle: Text('Hỏi xác nhận trước khi sửa tệp hoặc chạy lệnh', style: TextStyle(fontSize: 11)),
          ),
        ),
        PopupMenuItem(
          value: 'plan',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.visibility_outlined, size: 18, color: StudioTokens.piiViolet),
            title: Text('Chỉ đọc (Plan)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            subtitle: Text('Chặn sửa tệp & chạy shell — chỉ phân tích', style: TextStyle(fontSize: 11)),
          ),
        ),
        PopupMenuItem(
          value: 'accept_edits',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.edit_note_rounded, size: 18, color: StudioTokens.emerald),
            title: Text('Tự duyệt sửa tệp (Accept Edits)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            subtitle: Text('Tự cho phép ghi tệp trong Workspace; vẫn hỏi lệnh shell', style: TextStyle(fontSize: 11)),
          ),
        ),
        PopupMenuItem(
          value: 'auto',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.bolt_rounded, size: 18, color: StudioTokens.amber),
            title: Text('Tự động (Auto — không cần duyệt)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            subtitle: Text('Tự chạy trong WorkspaceJail; vẫn chặn .env & lệnh cấm', style: TextStyle(fontSize: 11)),
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: 15, color: color),
          ],
        ),
      ),
    );
  }
}

class _RuntimeOptionDropdown extends StatelessWidget {
  const _RuntimeOptionDropdown({
    required this.icon,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String value;
  final List<AcpConfigOptionChoice> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    final current = options
        .where((o) => o.value == value)
        .firstOrNull
        ?.name ??
        (options.isNotEmpty ? options.first.name : value);
    return PopupMenuButton<String>(
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final opt in options)
          PopupMenuItem<String>(
            value: opt.value,
            child: Row(
              children: [
                if (opt.value == value)
                  const Icon(Icons.check, size: 15, color: StudioTokens.mobiBlue)
                else
                  const SizedBox(width: 15),
                const SizedBox(width: 6),
                Text(opt.name, style: const TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: g.glassSubtleTint,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: g.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: g.activeAccentFg),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                current,
                overflow: TextOverflow.ellipsis,
                style: StudioTheme.mono(size: 10.5, color: g.textPrimary),
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 15, color: g.textMuted),
          ],
        ),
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
    required this.workspaceRootPath,
    required this.workspaceFiles,
    required this.parentBrowsePath,
    required this.daemonConnected,
    required this.activeAgentId,
    required this.piiMaskedCount,
    required this.messages,
    required this.onRefreshFiles,
    required this.onBrowseDir,
    required this.onOpenFile,
    required this.onOpenFullBrowser,
    required this.onTabChanged,
    required this.onToggleSourceView,
    required this.onSelectCitation,
    required this.onOpenChunkInspector,
  });

  final int activeTab;
  final int selectedCitation;
  final bool showMaskedSource;
  final bool lowPowerMode;
  final String workspaceRootPath;
  final List<WorkspaceFileEntry> workspaceFiles;
  final String? parentBrowsePath;
  final bool daemonConnected;
  final String activeAgentId;
  final int piiMaskedCount;
  final List<ChatEntry> messages;
  final VoidCallback onRefreshFiles;
  final ValueChanged<String> onBrowseDir;
  final ValueChanged<String> onOpenFile;
  final VoidCallback? onOpenFullBrowser;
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
                    label: 'Thư mục',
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
                  if (daemonConnected) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: StudioTokens.glassSubtle(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: StudioTokens.glassBorder(context),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.menu_book_outlined,
                                size: 16,
                                color: StudioTokens.mobiBlue,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Trích dẫn MCP trực tiếp',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Chưa có trích dẫn tài liệu nào trong phiên này. Khi Agent truy vấn Sổ tay cục bộ qua kb-mcp, các đoạn trích dẫn kèm vị trí Điều/Khoản sẽ hiển thị tại đây.',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: StudioTokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => onTabChanged(1),
                              icon: const Icon(
                                Icons.folder_open_outlined,
                                size: 15,
                              ),
                              label: const Text('Xem tệp dự án (Tab Thư mục)'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(2),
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
                  ],
                ] else if (activeTab == 1) ...[
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Thư mục dự án (WorkspaceJail)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: onRefreshFiles,
                        icon: const Icon(Icons.refresh, size: 16),
                        tooltip: 'Làm mới danh sách tệp từ đĩa',
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: StudioTokens.glassSubtle(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: StudioTokens.glassBorder(context),
                      ),
                    ),
                    child: Text(
                      workspaceRootPath.isEmpty
                          ? '(Khởi chạy rago-daemon để đọc thư mục cục bộ)'
                          : workspaceRootPath,
                      style: StudioTheme.mono(
                        size: 10.5,
                        color: StudioTokens.mobiBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!daemonConnected || workspaceFiles.isEmpty)
                    Text(
                      daemonConnected
                          ? 'Thư mục trống hoặc không có tệp hiển thị.'
                          : 'Chưa kết nối rago-daemon (127.0.0.1:8787). Khi kết nối, mọi tệp trong thư mục này sẽ hiển thị trực tiếp và agy acp sẽ chạy đúng tại đây.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: StudioTokens.textSecondary,
                      ),
                    )
                  else ...[
                    if (parentBrowsePath != null)
                      InkWell(
                        onTap: () => onBrowseDir(parentBrowsePath!),
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 4,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.subdirectory_arrow_left_rounded,
                                size: 14,
                                color: StudioTokens.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '.. (Quay lên)',
                                style: StudioTheme.mono(
                                  size: 11.5,
                                  weight: FontWeight.w600,
                                  color: StudioTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (final f in workspaceFiles.take(30))
                      InkWell(
                        onTap: () {
                          if (f.isDir) {
                            onBrowseDir(f.relativePath);
                          } else {
                            onOpenFile(f.relativePath);
                          }
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 4,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                f.isDir
                                    ? Icons.folder_rounded
                                    : f.extension == 'md'
                                        ? Icons.article_outlined
                                        : Icons.description_outlined,
                                size: 14,
                                color: f.isDir
                                    ? StudioTokens.mobiBlue
                                    : StudioTokens.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  f.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: StudioTheme.mono(
                                    size: 11.5,
                                    weight: f.isDir
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (!f.isDir)
                                Text(
                                  f.sizeBytes >= 1024
                                      ? '${(f.sizeBytes / 1024).toStringAsFixed(1)} KB'
                                      : '${f.sizeBytes} B',
                                  style: StudioTheme.mono(
                                    size: 10,
                                    color: StudioTokens.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  if (onOpenFullBrowser != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onOpenFullBrowser,
                        icon: const Icon(Icons.folder_copy_outlined, size: 15),
                        label: const Text('Mở trình duyệt Tệp & Markdown'),
                      ),
                    ),
                  ],
                  if (!daemonConnected) ...[
                    const Divider(height: 22),
                    const Text(
                      'Cấu trúc văn bản',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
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
                  ],
                ] else ...[
                  if (daemonConnected) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: StudioTokens.glassSubtle(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: StudioTokens.glassBorder(context),
                        ),
                      ),
                      child: Text(
                        '[DAEMON_LIVE]\n'
                        'Agent: $activeAgentId\n'
                        'PII đã che trong phiên: $piiMaskedCount\n'
                        'WorkspaceJail: ${workspaceRootPath.isEmpty ? "—" : workspaceRootPath}',
                        style: StudioTheme.mono(
                          size: 11,
                          color: StudioTokens.emerald,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final m in messages.where((e) => e.toolName != null))
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSubtle(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: StudioTokens.glassBorder(context),
                          ),
                        ),
                        child: Text(
                          '[TOOL ${m.toolCompleted ? "DONE" : "RUNNING"}] '
                          '${m.toolDurationMs != null ? "${m.toolDurationMs}ms" : ""}\n'
                          '${m.toolName}',
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: StudioTheme.mono(
                            size: 10.5,
                            color: StudioTokens.mobiBlue,
                          ),
                        ),
                      ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: StudioTokens.glassSubtle(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: StudioTokens.glassBorder(context),
                        ),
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
                        border: Border.all(
                          color: StudioTokens.glassBorder(context),
                        ),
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
