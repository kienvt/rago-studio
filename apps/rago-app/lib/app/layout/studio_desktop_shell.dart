import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/daemon/governance_providers.dart';
import '../../core/daemon/knowledge_providers.dart';
import '../../core/daemon/studio_providers.dart';
import '../../features/security/hitl_permission_modal.dart';
import '../theme/studio_theme.dart';
import '../theme/studio_tokens.dart';
import '../widgets/civic_crest.dart';
import '../widgets/liquid_glass.dart';

/// Canonical Sitemap routes for GovAgent Studio Desktop & Mobile Preview.
enum StudioRoute {
  // Flow 1 — Onboarding & Security Entry (Full-screen, outside Desktop Shell)
  setupWizard,
  vaultUnlock,
  workspaceSwitcher,

  // Flow 2 — Core Desktop Agent Workspace (Shell-hosted)
  mainWorkspace,
  workspaceFiles,
  newSessionPicker,
  diffFileReview,
  splitMultiAgent,
  templatesLibrary,

  // Flow 3 — Local Knowledge Base (Shell-hosted)
  notebooksDashboard,
  notebookDetail,
  documentChunkInspector,
  ingestionOcrQueue,

  // Flow 4 — Government Security, DLP & Audit (Shell-hosted)
  liveSessionPiiVault,
  auditLogExport,
  policyGateEditor,

  // Flow 5 — System, ACP & MCP Infrastructure (Shell-hosted)
  acpAgentsManager,
  mcpServersRegistry,
  skillsPlugins,
  inferenceStorageSync,
  motionPreview,

  // Flow 6 — Mobile Companion Preview Frame
  mobilePreview,
}

/// Apple macOS Tahoe Liquid Glass Desktop Shell:
/// - Luminous Ambient Mesh Backdrop (Light & Dark adaptive)
/// - Floating Frosted Glass Top Command Bar (`radius: 18`)
/// - Floating Detached Liquid Glass Left Sidebar (`244px`, `radius: 20`)
/// - Floating Liquid Glass Content Stage (`radius: 20`)
/// Automatically degrades GPU blur cleanly when `lowPowerMode == true`.
class StudioDesktopShell extends ConsumerStatefulWidget {
  const StudioDesktopShell({
    super.key,
    required this.activeRoute,
    required this.onNavigate,
    required this.child,
  });

  final StudioRoute activeRoute;
  final ValueChanged<StudioRoute> onNavigate;
  final Widget child;

  @override
  ConsumerState<StudioDesktopShell> createState() => _StudioDesktopShellState();
}

class _StudioDesktopShellState extends ConsumerState<StudioDesktopShell> {
  bool _securityExpanded = true;

  bool get _isWorkspaceSection =>
      widget.activeRoute == StudioRoute.mainWorkspace ||
      widget.activeRoute == StudioRoute.newSessionPicker ||
      widget.activeRoute == StudioRoute.diffFileReview ||
      widget.activeRoute == StudioRoute.splitMultiAgent;

  bool get _isNotebooksSection =>
      widget.activeRoute == StudioRoute.notebooksDashboard ||
      widget.activeRoute == StudioRoute.notebookDetail ||
      widget.activeRoute == StudioRoute.documentChunkInspector ||
      widget.activeRoute == StudioRoute.ingestionOcrQueue;

  bool get _isSecuritySection =>
      widget.activeRoute == StudioRoute.auditLogExport ||
      widget.activeRoute == StudioRoute.liveSessionPiiVault ||
      widget.activeRoute == StudioRoute.policyGateEditor;

  bool get _isSystemSection =>
      widget.activeRoute == StudioRoute.acpAgentsManager ||
      widget.activeRoute == StudioRoute.mcpServersRegistry ||
      widget.activeRoute == StudioRoute.skillsPlugins ||
      widget.activeRoute == StudioRoute.inferenceStorageSync ||
      widget.activeRoute == StudioRoute.motionPreview;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final studioCtrl = ref.read(studioProvider.notifier);
    final kb = ref.watch(knowledgeProvider);
    final kbCtrl = ref.read(knowledgeProvider.notifier);
    final gov = ref.watch(governanceProvider);
    final govCtrl = ref.read(governanceProvider.notifier);
    final g = GlassPalette.of(context);

    final showSecurityChildren = _securityExpanded || _isSecuritySection;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidGlassBackdrop(
        lowPowerMode: s.lowPowerMode,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              // 1. FLOATING LIQUID GLASS TOP COMMAND BAR
              _SharedTopCommandBar(
                workspaceName: s.workspaceName,
                classification: s.classification,
                activeAgentId: s.activeAgentId,
                piiCount: gov.piiRows.length,
                lowPowerMode: s.lowPowerMode,
                darkMode: s.darkMode,
                pendingApprovalsCount: s.pendingApprovals.length,
                onOpenWorkspaceSwitcher: () =>
                    widget.onNavigate(StudioRoute.workspaceSwitcher),
                onAgentChanged: studioCtrl.setActiveAgent,
                onOpenPiiVault: () =>
                    widget.onNavigate(StudioRoute.liveSessionPiiVault),
                onLockVault: () {
                  govCtrl.lockVaultNow();
                  widget.onNavigate(StudioRoute.vaultUnlock);
                },
                onOpenMobilePreview: () =>
                    widget.onNavigate(StudioRoute.mobilePreview),
                onToggleLowPower: studioCtrl.toggleLowPowerMode,
                onToggleTheme: studioCtrl.toggleDarkMode,
                onOpenSettings: () =>
                    widget.onNavigate(StudioRoute.inferenceStorageSync),
                onOpenHitl: () {
                  if (s.pendingApprovals.isEmpty) return;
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

              const SizedBox(height: 10),

              // 2. FLOATING DETACHED SIDEBAR + FLOATING CONTENT STAGE
              Expanded(
                child: Row(
                  children: [
                    // Floating macOS Tahoe Crystal Liquid Glass Sidebar (244px)
                    SizedBox(
                      width: StudioTokens.desktopLeftRailWidth,
                      child: LiquidGlassSurface(
                        borderRadius: StudioTokens.radiusPanel,
                        blurSigma: 32,
                        lowPowerMode: s.lowPowerMode,
                        child: Column(
                          children: [
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.all(10),
                                children: [
                                  _RailItem(
                                    icon: Icons.chat_bubble_outline_rounded,
                                    label: 'Không gian làm việc',
                                    active: _isWorkspaceSection,
                                    onTap: () => widget
                                        .onNavigate(StudioRoute.mainWorkspace),
                                  ),
                                  _RailItem(
                                    icon: Icons.folder_copy_outlined,
                                    label: 'Tệp & Tài liệu',
                                    active: widget.activeRoute ==
                                        StudioRoute.workspaceFiles,
                                    onTap: () => widget
                                        .onNavigate(StudioRoute.workspaceFiles),
                                  ),
                                  _RailItem(
                                    icon: Icons.menu_book_rounded,
                                    label: 'Sổ tay tri thức',
                                    active: _isNotebooksSection,
                                    onTap: () => widget.onNavigate(
                                      StudioRoute.notebooksDashboard,
                                    ),
                                  ),
                                  _RailItem(
                                    icon: Icons.library_books_rounded,
                                    label: 'Thư viện mẫu',
                                    active: widget.activeRoute ==
                                        StudioRoute.templatesLibrary,
                                    onTap: () => widget.onNavigate(
                                      StudioRoute.templatesLibrary,
                                    ),
                                  ),
                                  _RailItem(
                                    icon: Icons.policy_outlined,
                                    label: 'Nhật ký & Chính sách',
                                    active: _isSecuritySection &&
                                        !showSecurityChildren,
                                    trailing: Icon(
                                      showSecurityChildren
                                          ? Icons.expand_less_rounded
                                          : Icons.expand_more_rounded,
                                      size: 16,
                                      color: g.textMuted,
                                    ),
                                    onTap: () => setState(
                                      () => _securityExpanded =
                                          !_securityExpanded,
                                    ),
                                  ),
                                  if (showSecurityChildren) ...[
                                    _RailSubItem(
                                      label: 'Nhật ký kiểm toán',
                                      active: widget.activeRoute ==
                                          StudioRoute.auditLogExport,
                                      onTap: () => widget.onNavigate(
                                        StudioRoute.auditLogExport,
                                      ),
                                    ),
                                    _RailSubItem(
                                      label: 'Kho PII phiên',
                                      badgeText: '${gov.piiRows.length}',
                                      active: widget.activeRoute ==
                                          StudioRoute.liveSessionPiiVault,
                                      onTap: () => widget.onNavigate(
                                        StudioRoute.liveSessionPiiVault,
                                      ),
                                    ),
                                    _RailSubItem(
                                      label: 'Quy tắc PolicyGate & DLP',
                                      active: widget.activeRoute ==
                                          StudioRoute.policyGateEditor,
                                      onTap: () => widget.onNavigate(
                                        StudioRoute.policyGateEditor,
                                      ),
                                    ),
                                  ],
                                  _RailItem(
                                    icon: Icons.tune_rounded,
                                    label: 'Hệ thống',
                                    active: _isSystemSection,
                                    onTap: () => widget.onNavigate(
                                      StudioRoute.acpAgentsManager,
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Recent Sessions
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'PHIÊN GẦN ĐÂY',
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: g.textMuted,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ),
                                        InkWell(
                                          onTap: () => widget.onNavigate(
                                            StudioRoute.newSessionPicker,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            child: Text(
                                              '+ Mới',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: g.activeAccentFg,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  for (final title in s.sessionTitles)
                                    _SessionTile(
                                      title: title,
                                      active: _isWorkspaceSection &&
                                          s.activeSessionTitle == title,
                                      onTap: () {
                                        studioCtrl.selectSession(title);
                                        widget.onNavigate(
                                          StudioRoute.mainWorkspace,
                                        );
                                      },
                                    ),

                                  const SizedBox(height: 16),

                                  // Local MCP Notebooks
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'SỔ TAY CỤC BỘ (MCP)',
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: g.textMuted,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ),
                                        InkWell(
                                          onTap: () => widget.onNavigate(
                                            StudioRoute.ingestionOcrQueue,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            child: Text(
                                              '+ OCR',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: g.activeAccentFg,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  for (final nb in kb.notebooks.take(3))
                                    _NotebookShortcutTile(
                                      title: nb.title,
                                      count: '${nb.totalSources} nguồn',
                                      dotColor:
                                          StudioTokens.classificationStyle(
                                        nb.classification,
                                      ).fg,
                                      active: widget.activeRoute ==
                                              StudioRoute.notebookDetail &&
                                          kb.activeNotebook.id == nb.id,
                                      onTap: () {
                                        kbCtrl.selectNotebook(nb.id);
                                        widget.onNavigate(
                                          StudioRoute.notebookDetail,
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),

                            // Floating Liquid Glass Storage Footer Capsule
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                              child: LiquidGlassSurface(
                                borderRadius: 14,
                                blurSigma: 24,
                                lowPowerMode: s.lowPowerMode,
                                showShadow: false,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: StudioTokens.emerald,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        'SQLite • SQLCipher • FTS5',
                                        overflow: TextOverflow.ellipsis,
                                        style: StudioTheme.mono(
                                          size: 10.5,
                                          weight: FontWeight.w600,
                                          color: g.textSecondary,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.verified_user_rounded,
                                      size: 13,
                                      color: g.activeAccentFg,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Floating Liquid Glass Main Content Stage
                    Expanded(
                      child: LiquidGlassSurface(
                        borderRadius: StudioTokens.radiusPanel,
                        blurSigma: 20,
                        strong: true,
                        lowPowerMode: s.lowPowerMode,
                        child: widget.child,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared Apple-style Liquid Glass segmented tab strip for System & Infra (`17`, `18`, `19`, `60fps`).
class SystemInfraTabBar extends StatelessWidget {
  const SystemInfraTabBar({
    super.key,
    required this.activeRoute,
    required this.onNavigate,
  });

  final StudioRoute activeRoute;
  final ValueChanged<StudioRoute> onNavigate;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: g.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: LiquidGlassSurface(
                borderRadius: 999,
                blurSigma: 24,
                showShadow: true,
                padding: const EdgeInsets.all(3),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _InfraTab(
                        label: 'Agent ACP',
                        active: activeRoute == StudioRoute.acpAgentsManager,
                        onTap: () => onNavigate(StudioRoute.acpAgentsManager),
                      ),
                      const SizedBox(width: 2),
                      _InfraTab(
                        label: 'Máy chủ MCP',
                        active: activeRoute == StudioRoute.mcpServersRegistry,
                        onTap: () => onNavigate(StudioRoute.mcpServersRegistry),
                      ),
                      const SizedBox(width: 2),
                      _InfraTab(
                        label: 'Skills & Plugins',
                        active: activeRoute == StudioRoute.skillsPlugins,
                        onTap: () => onNavigate(StudioRoute.skillsPlugins),
                      ),
                      const SizedBox(width: 2),
                      _InfraTab(
                        label: 'Mô hình & Đồng bộ',
                        active:
                            activeRoute == StudioRoute.inferenceStorageSync,
                        onTap: () =>
                            onNavigate(StudioRoute.inferenceStorageSync),
                      ),
                      const SizedBox(width: 2),
                      _InfraTab(
                        label: 'Hiệu ứng 60fps',
                        active: activeRoute == StudioRoute.motionPreview,
                        onTap: () => onNavigate(StudioRoute.motionPreview),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => onNavigate(StudioRoute.setupWizard),
            icon: const Icon(Icons.tune_rounded, size: 14),
            label: const Text('Thiết lập'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              textStyle: const TextStyle(fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfraTab extends StatelessWidget {
  const _InfraTab({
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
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
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? g.activeAccentFg : g.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SharedTopCommandBar extends StatelessWidget {
  const _SharedTopCommandBar({
    required this.workspaceName,
    required this.classification,
    required this.activeAgentId,
    required this.piiCount,
    required this.lowPowerMode,
    required this.darkMode,
    required this.pendingApprovalsCount,
    required this.onOpenWorkspaceSwitcher,
    required this.onAgentChanged,
    required this.onOpenPiiVault,
    required this.onLockVault,
    required this.onOpenMobilePreview,
    required this.onToggleLowPower,
    required this.onToggleTheme,
    required this.onOpenSettings,
    required this.onOpenHitl,
  });

  final String workspaceName;
  final String classification;
  final String activeAgentId;
  final int piiCount;
  final bool lowPowerMode;
  final bool darkMode;
  final int pendingApprovalsCount;
  final VoidCallback onOpenWorkspaceSwitcher;
  final ValueChanged<String> onAgentChanged;
  final VoidCallback onOpenPiiVault;
  final VoidCallback onLockVault;
  final VoidCallback onOpenMobilePreview;
  final VoidCallback onToggleLowPower;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenHitl;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return SizedBox(
      height: StudioTokens.desktopTopBarHeight,
      child: LiquidGlassSurface(
        borderRadius: 18,
        blurSigma: 26,
        lowPowerMode: lowPowerMode,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            const CivicShieldCrest(size: 21),
            const SizedBox(width: 8),
            Text(
              'GovAgent Studio',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: g.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(width: 8),
            Container(width: 1, height: 16, color: g.divider),
            const SizedBox(width: 8),

            // Clickable Workspace Switcher Glass Pill
            Flexible(
              child: LiquidGlassPill(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                onTap: onOpenWorkspaceSwitcher,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        workspaceName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: g.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.unfold_more_rounded,
                      size: 14,
                      color: g.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            ClassificationBadge(label: classification),
            const SizedBox(width: 10),

            // Active Agent Selector Glass Capsule
            LiquidGlassPill(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: activeAgentId,
                  isDense: true,
                  dropdownColor: g.isDark
                      ? const Color(0xF0131C2E)
                      : const Color(0xF5FFFFFF),
                  style: StudioTheme.mono(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: g.textPrimary,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'acp:agy', child: Text('agy acp')),
                    DropdownMenuItem(
                      value: 'acp:pi-acp',
                      child: Text('pi-acp'),
                    ),
                    DropdownMenuItem(
                      value: 'acp:claude-agent-acp',
                      child: Text('claude-agent-acp'),
                    ),
                    DropdownMenuItem(
                      value: 'rago:on-prem',
                      child: Text('On-Prem LLM'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) onAgentChanged(v);
                  },
                ),
              ),
            ),

            const Spacer(),

            // PII Vault Glass Pill
            InkWell(
              onTap: onOpenPiiVault,
              borderRadius: BorderRadius.circular(999),
              child: PiiTokenPill(displayText: 'Kho PII: $piiCount mục'),
            ),
            const SizedBox(width: 6),

            // HITL Alert Pill
            if (pendingApprovalsCount > 0) ...[
              LiquidGlassPill(
                onTap: onOpenHitl,
                tintColor: g.isDark
                    ? const Color(0x45E31837)
                    : StudioTokens.civicRedSoft,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.gpp_maybe_rounded,
                      size: 13,
                      color: StudioTokens.civicRed,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$pendingApprovalsCount chờ duyệt',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: StudioTokens.civicRed,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
            ],

            IconButton(
              onPressed: onOpenMobilePreview,
              icon: Icon(
                Icons.smartphone_rounded,
                size: 17,
                color: g.textSecondary,
              ),
              tooltip: 'Xem trước Mobile Companion (iOS 26 Liquid Glass)',
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              onPressed: onToggleLowPower,
              icon: Icon(
                Icons.bolt_rounded,
                size: 17,
                color: lowPowerMode ? StudioTokens.amber : g.textSecondary,
              ),
              tooltip: lowPowerMode
                  ? 'Đang tắt blur (Tiết kiệm GPU)'
                  : 'Bật chế độ tiết kiệm GPU (tắt Liquid Glass blur)',
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              onPressed: onToggleTheme,
              icon: Icon(
                darkMode
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                size: 17,
                color: g.textSecondary,
              ),
              tooltip: darkMode
                  ? 'Chuyển sang Light Liquid Glass'
                  : 'Chuyển sang Dark Liquid Glass',
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              onPressed: onLockVault,
              icon: Icon(Icons.lock_rounded, size: 17, color: g.textSecondary),
              tooltip: 'Khóa Kho SQLCipher & xóa PII khỏi RAM',
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              onPressed: onOpenSettings,
              icon: Icon(
                Icons.settings_rounded,
                size: 17,
                color: g.textSecondary,
              ),
              tooltip: 'Cài đặt hạ tầng & đồng bộ',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          gradient: active
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [g.activeLensTop, g.activeLensBottom],
                )
              : null,
          color: active ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: active ? g.rimBorder : Colors.transparent,
            width: 1,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: g.shadowColor.withValues(alpha: 0.14),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                    spreadRadius: -2,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 17,
              color: active ? g.activeAccentFg : g.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? g.activeAccentFg : g.textPrimary,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _RailSubItem extends StatelessWidget {
  const _RailSubItem({
    required this.label,
    required this.active,
    required this.onTap,
    this.badgeText,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        margin: const EdgeInsets.only(left: 20, bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
        decoration: BoxDecoration(
          gradient: active
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [g.activeLensTop, g.activeLensBottom],
                )
              : null,
          color: active ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: active ? g.rimBorder : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? g.activeAccentFg : g.textMuted,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? g.activeAccentFg : g.textSecondary,
                ),
              ),
            ),
            if (badgeText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: g.isDark
                      ? const Color(0x38A78BFA)
                      : StudioTokens.piiVioletSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeText!,
                  style: StudioTheme.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: g.isDark
                        ? const Color(0xFFDDD6FE)
                        : StudioTokens.piiViolet,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.title,
    required this.active,
    required this.onTap,
  });

  final String title;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6.5),
        decoration: BoxDecoration(
          color: active ? g.glassSubtleTint : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 13,
              color: active ? g.activeAccentFg : g.textMuted,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: g.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotebookShortcutTile extends StatelessWidget {
  const _NotebookShortcutTile({
    required this.title,
    required this.count,
    required this.dotColor,
    required this.active,
    required this.onTap,
  });

  final String title;
  final String count;
  final Color dotColor;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6.5),
        decoration: BoxDecoration(
          color: active ? g.activeAccentBg : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: g.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              count,
              style: StudioTheme.mono(size: 10, color: g.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
