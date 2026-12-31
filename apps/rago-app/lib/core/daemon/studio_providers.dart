import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'daemon_sidecar.dart';
import 'sse_transport.dart';
import 'studio_api_client.dart';
import '../agui/agui_events.dart';

class ChatEntry {
  const ChatEntry({
    required this.id,
    required this.role,
    required this.text,
    this.agentLabel,
    this.thinkingSteps = const [],
    this.toolName,
    this.toolOutput,
    this.toolDurationMs,
    this.toolCompleted = true,
    this.isStreaming = false,
  });

  final String id;
  final String role; // 'user' | 'assistant'
  final String text;
  final String? agentLabel;
  final List<String> thinkingSteps;
  final String? toolName;
  final String? toolOutput;
  final int? toolDurationMs;
  final bool toolCompleted;
  final bool isStreaming;

  ChatEntry copyWith({
    String? text,
    List<String>? thinkingSteps,
    String? toolName,
    String? toolOutput,
    int? toolDurationMs,
    bool? toolCompleted,
    bool? isStreaming,
  }) {
    return ChatEntry(
      id: id,
      role: role,
      text: text ?? this.text,
      agentLabel: agentLabel,
      thinkingSteps: thinkingSteps ?? this.thinkingSteps,
      toolName: toolName ?? this.toolName,
      toolOutput: toolOutput ?? this.toolOutput,
      toolDurationMs: toolDurationMs ?? this.toolDurationMs,
      toolCompleted: toolCompleted ?? this.toolCompleted,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}

class StudioState {
  const StudioState({
    this.daemonUrl = 'http://127.0.0.1:8787',
    this.daemonConnected = false,
    this.darkMode = false,
    this.lowPowerMode = false,
    this.operatingMode = 'hybrid',
    this.workspaceName = 'Dự án Cổng Dịch vụ Công 2026',
    this.workspaceRootPath = '',
    this.workspaceFiles = const [],
    this.currentBrowsePath = '',
    this.parentBrowsePath,
    this.selectedFileDoc,
    this.selectedFileError,
    this.isLoadingFile = false,
    this.activeSessionTitle = 'Rà soát hồ sơ Luật AI 134',
    this.sessionTitles = const [
      'Rà soát hồ sơ Luật AI 134',
      'Soạn công văn gửi Bộ KH&CN',
      'Kiểm tra diff PolicyGate',
    ],
    this.composerDraft = '',
    this.classification = 'NỘI BỘ',
    this.activeAgentId = 'acp:agy',
    this.activeMode = 'plan',
    this.permissionMode = 'default',
    this.selectedModelId = '',
    this.selectedThoughtLevel = 'high',
    this.agentOptions,
    this.skills = const [],
    this.plugins = const [],
    this.piiMaskedCount = 3,
    this.acpAgents = const [],
    this.pendingApprovals = const [],
    this.messages = const [],
    this.selectedCitation = 1,
    this.showMaskedSource = false,
    this.lastHandshake,
    this.isScanning = false,
    this.isSending = false,
  });

  final String daemonUrl;
  final bool daemonConnected;
  final bool darkMode;
  final bool lowPowerMode;
  final String operatingMode;
  final String workspaceName;
  final String workspaceRootPath;
  final List<WorkspaceFileEntry> workspaceFiles;
  final String currentBrowsePath;
  final String? parentBrowsePath;
  final WorkspaceFileDocument? selectedFileDoc;
  final String? selectedFileError;
  final bool isLoadingFile;
  final String activeSessionTitle;
  final List<String> sessionTitles;
  final String composerDraft;
  final String classification;
  final String activeAgentId;
  final String activeMode;
  final String permissionMode; // 'default' | 'plan' | 'accept_edits' | 'auto'
  final String selectedModelId;
  final String selectedThoughtLevel;
  final AcpRuntimeOptionsModel? agentOptions;
  final List<SkillEntryModel> skills;
  final List<PluginEntryModel> plugins;
  final int piiMaskedCount;
  final List<AcpAgentModel> acpAgents;
  final List<PendingApprovalModel> pendingApprovals;
  final List<ChatEntry> messages;
  final int selectedCitation;
  final bool showMaskedSource;
  final AcpHandshakeResultModel? lastHandshake;
  final bool isScanning;
  final bool isSending;

  StudioState copyWith({
    String? daemonUrl,
    bool? daemonConnected,
    bool? darkMode,
    bool? lowPowerMode,
    String? operatingMode,
    String? workspaceName,
    String? workspaceRootPath,
    List<WorkspaceFileEntry>? workspaceFiles,
    String? currentBrowsePath,
    String? parentBrowsePath,
    bool clearParentBrowsePath = false,
    WorkspaceFileDocument? selectedFileDoc,
    bool clearSelectedFileDoc = false,
    String? selectedFileError,
    bool clearSelectedFileError = false,
    bool? isLoadingFile,
    String? activeSessionTitle,
    List<String>? sessionTitles,
    String? composerDraft,
    String? classification,
    String? activeAgentId,
    String? activeMode,
    String? permissionMode,
    String? selectedModelId,
    String? selectedThoughtLevel,
    AcpRuntimeOptionsModel? agentOptions,
    List<SkillEntryModel>? skills,
    List<PluginEntryModel>? plugins,
    int? piiMaskedCount,
    List<AcpAgentModel>? acpAgents,
    List<PendingApprovalModel>? pendingApprovals,
    List<ChatEntry>? messages,
    int? selectedCitation,
    bool? showMaskedSource,
    AcpHandshakeResultModel? lastHandshake,
    bool? isScanning,
    bool? isSending,
  }) {
    return StudioState(
      daemonUrl: daemonUrl ?? this.daemonUrl,
      daemonConnected: daemonConnected ?? this.daemonConnected,
      darkMode: darkMode ?? this.darkMode,
      lowPowerMode: lowPowerMode ?? this.lowPowerMode,
      operatingMode: operatingMode ?? this.operatingMode,
      workspaceName: workspaceName ?? this.workspaceName,
      workspaceRootPath: workspaceRootPath ?? this.workspaceRootPath,
      workspaceFiles: workspaceFiles ?? this.workspaceFiles,
      currentBrowsePath: currentBrowsePath ?? this.currentBrowsePath,
      parentBrowsePath: clearParentBrowsePath
          ? null
          : (parentBrowsePath ?? this.parentBrowsePath),
      selectedFileDoc: clearSelectedFileDoc
          ? null
          : (selectedFileDoc ?? this.selectedFileDoc),
      selectedFileError: clearSelectedFileError
          ? null
          : (selectedFileError ?? this.selectedFileError),
      isLoadingFile: isLoadingFile ?? this.isLoadingFile,
      activeSessionTitle: activeSessionTitle ?? this.activeSessionTitle,
      sessionTitles: sessionTitles ?? this.sessionTitles,
      composerDraft: composerDraft ?? this.composerDraft,
      classification: classification ?? this.classification,
      activeAgentId: activeAgentId ?? this.activeAgentId,
      activeMode: activeMode ?? this.activeMode,
      permissionMode: permissionMode ?? this.permissionMode,
      selectedModelId: selectedModelId ?? this.selectedModelId,
      selectedThoughtLevel: selectedThoughtLevel ?? this.selectedThoughtLevel,
      agentOptions: agentOptions ?? this.agentOptions,
      skills: skills ?? this.skills,
      plugins: plugins ?? this.plugins,
      piiMaskedCount: piiMaskedCount ?? this.piiMaskedCount,
      acpAgents: acpAgents ?? this.acpAgents,
      pendingApprovals: pendingApprovals ?? this.pendingApprovals,
      messages: messages ?? this.messages,
      selectedCitation: selectedCitation ?? this.selectedCitation,
      showMaskedSource: showMaskedSource ?? this.showMaskedSource,
      lastHandshake: lastHandshake ?? this.lastHandshake,
      isScanning: isScanning ?? this.isScanning,
      isSending: isSending ?? this.isSending,
    );
  }
}

class StudioController extends StateNotifier<StudioState> {
  StudioController({StudioApiClient? apiClient})
      : _api = apiClient ?? StudioApiClient(baseUrl: 'http://127.0.0.1:8787'),
        super(_seedInitialState()) {
    refreshDaemon();
  }

  StudioApiClient _api;
  final DaemonSidecarLauncher _sidecar = DaemonSidecarLauncher();
  StreamSubscription<Map<String, dynamic>>? _approvalsSub;
  Timer? _approvalsPollTimer;

  /// Launches the bundled `rago-daemon --local` sidecar on native Desktop platforms
  /// (no-op on Web/Mobile) and binds `StudioApiClient` to its ephemeral URL + Bearer token.
  Future<bool> launchLocalSidecar({String? workspacePath}) async {
    final handle = await _sidecar.startLocalSidecar(
      workspacePath: workspacePath,
    );
    if (handle == null) return false;
    _api = StudioApiClient(baseUrl: handle.url, authToken: handle.token);
    state = state.copyWith(daemonUrl: handle.url);
    await refreshDaemon();
    return state.daemonConnected;
  }

  void _subscribeApprovalsStream() {
    _approvalsSub?.cancel();
    _approvalsPollTimer?.cancel();

    // On Web browsers, holding an infinite XHR SSE socket leaks Chrome's
    // 6-connection HTTP/1.1 pool and never emits incremental events.
    // Poll cleanly every 2s instead so POST /v1/ag-ui always has instant slots!
    if (preferPollingForBackgroundApprovals) {
      _approvalsPollTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) async {
          if (!state.daemonConnected) return;
          final live = await _api.listApprovals();
          if (mounted) {
            state = state.copyWith(pendingApprovals: live);
          }
        },
      );
      return;
    }

    _approvalsSub = _api.streamApprovals().listen(
      (evt) {
        final type = evt['type'] as String?;
        if (type == 'created' && evt['approval'] is Map<String, dynamic>) {
          final item = PendingApprovalModel.fromJson(
            evt['approval'] as Map<String, dynamic>,
          );
          final exists = state.pendingApprovals.any((a) => a.id == item.id);
          if (!exists) {
            state = state.copyWith(
              pendingApprovals: [item, ...state.pendingApprovals],
            );
          }
        } else if (type == 'resolved') {
          final id =
              (evt['approval_id'] ?? evt['approvalId'] ?? evt['id']) as String?;
          if (id != null) {
            state = state.copyWith(
              pendingApprovals:
                  state.pendingApprovals.where((a) => a.id != id).toList(),
            );
          }
        }
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _approvalsSub?.cancel();
    _approvalsPollTimer?.cancel();
    unawaited(_sidecar.stop());
    super.dispose();
  }

  static StudioState _seedInitialState() {
    return const StudioState(
      plugins: [
        PluginEntryModel(
          id: 'vn-pii-detector',
          name: 'VN PII Detector (MaskVault 2 chiều)',
          category: 'Bảo mật & DLP',
          version: '0.4.0',
          description:
              'Ẩn danh CCCD 12 số (63 mã tỉnh), MST mod-11, thẻ BHYT & SĐT VN trước khi gửi ra cloud.',
          enabled: true,
          locked: false,
          status: 'Đang hoạt động',
        ),
        PluginEntryModel(
          id: 'workspace-jail',
          name: 'WorkspaceJail (Cô lập thư mục & chống symlink escape)',
          category: 'Hàng rào lõi',
          version: '0.4.0',
          description:
              'Khóa cứng thao tác đọc/ghi tệp & lệnh trong thư mục gốc Workspace (không thể tắt).',
          enabled: true,
          locked: true,
          status: 'Bắt buộc bật',
        ),
        PluginEntryModel(
          id: 'policygate-ast',
          name: 'PolicyGate AST & Glob Denylist',
          category: 'Hàng rào lõi',
          version: '0.4.0',
          description:
              'Chặn tuyệt đối .env, *.pem, ~/.ssh/**, rm -rf / ngay cả ở chế độ Auto.',
          enabled: true,
          locked: true,
          status: 'Bắt buộc bật',
        ),
        PluginEntryModel(
          id: 'kb-mcp-server',
          name: 'kb-mcp (Kho Tri thức Cục bộ SQLite FTS5 + Vec)',
          category: 'Công cụ MCP',
          version: '0.4.0',
          description:
              'Bơm công cụ search_knowledge & read_document_chunk vào mọi ACP agent.',
          enabled: true,
          locked: false,
          status: 'Đang hoạt động',
        ),
      ],
      acpAgents: [
        AcpAgentModel(
          id: 'agy',
          displayName: 'agy acp',
          command: '/usr/local/bin/agy',
          args: ['acp'],
          envAllowlist: ['GEMINI_API_KEY', 'HTTP_PROXY'],
          onPremVerified: false,
          enabled: true,
          description: 'Đã sẵn sàng • Hỗ trợ MCP & Plan',
          detected: true,
          resolvedPath: '/Users/kienvt/.local/bin/agy',
        ),
        AcpAgentModel(
          id: 'pi-acp',
          displayName: 'pi-acp',
          command: '/opt/homebrew/bin/pi',
          args: [],
          envAllowlist: ['OPENAI_API_KEY'],
          onPremVerified: false,
          enabled: true,
          description: 'Sẵn sàng • Nhẹ cho tác vụ mã nguồn',
          detected: true,
          resolvedPath: '/opt/homebrew/bin/pi',
        ),
        AcpAgentModel(
          id: 'claude-agent-acp',
          displayName: 'claude-agent-acp',
          command: 'claude-agent-acp',
          args: [],
          envAllowlist: ['ANTHROPIC_API_KEY'],
          onPremVerified: false,
          enabled: true,
          description: 'Phân tích văn bản dài & sửa mã nguồn',
          detected: false,
        ),
        AcpAgentModel(
          id: 'on-prem',
          displayName: 'On-Prem LLM (vLLM)',
          command: 'rago:on-prem',
          args: [],
          envAllowlist: [],
          onPremVerified: true,
          enabled: true,
          description: 'Nội bộ 100% • Cho phép tài liệu MẬT',
          detected: true,
          resolvedPath: 'https://vllm.internal.gov.vn/v1',
        ),
      ],
      pendingApprovals: [
        PendingApprovalModel(
          id: 'cp_8f2a19',
          sessionId: 'sess_01',
          agentId: 'pi-acp',
          actionKind: 'exec_terminal',
          toolName: 'terminal/create',
          title: 'Yêu cầu chạy lệnh (terminal/create)',
          summary: 'Chạy bộ kiểm thử rago-security và đối soát chính sách',
          policyNotice:
              'PolicyGate: Rủi ro Trung bình — Lệnh thực thi shell có đọc tệp cấu hình chính sách (yêu cầu xác nhận theo Luật AI 134/2025).',
          riskLevel: 'medium',
          commandPreview:
              'cargo test -p rago-security -- --nocapture && git diff --stat configs/policy.gov-vn.toml',
        ),
        PendingApprovalModel(
          id: 'cp_diff_02',
          sessionId: 'sess_01',
          agentId: 'agy acp',
          actionKind: 'write_file',
          toolName: 'fs/write_text_file',
          title: 'Yêu cầu ghi tệp (fs/write_text_file)',
          summary: 'crates/rago-security/src/policy.rs (+12 / -2 dòng)',
          policyNotice:
              'PolicyGate: Kiểm duyệt Unified Diff trước khi ghi vào đĩa cục bộ.',
          riskLevel: 'low',
          diffPath: 'crates/rago-security/src/policy.rs',
          addedLines: 12,
          removedLines: 2,
        ),
      ],
      messages: [
        ChatEntry(
          id: 'u1',
          role: 'user',
          text:
              'Kiểm tra điều kiện thẩm định hồ sơ công dân Nguyễn Văn A (CCCD 001095012345) theo Nghị định 142/2026 và đối chiếu các yêu cầu giám sát con người.',
        ),
        ChatEntry(
          id: 'a1',
          role: 'assistant',
          agentLabel: 'agy acp',
          thinkingSteps: [
            '1. Che dữ liệu định danh qua Kho PII cục bộ',
            '2. Truy vấn Sổ tay tri thức qua MCP',
            '3. Tổng hợp căn cứ kèm trích dẫn Điều/Khoản',
          ],
          toolName: 'mcp: search_knowledge',
          toolDurationMs: 120,
          text:
              'Căn cứ quy định hiện hành đối với hệ thống AI rủi ro cao, hồ sơ công dân cần đáp ứng 03 yêu cầu bắt buộc:\n\n'
              '1. Có cơ chế giám sát và phê duyệt của con người (HITL) trước khi ban hành quyết định hành chính [1].\n'
              '2. Toàn bộ dữ liệu định danh cá nhân phải được ẩn danh trước khi gửi tới mô hình xử lý [2].\n'
              '3. Lưu vết nhật ký kiểm toán không thể chối bỏ trong tối thiểu 24 tháng [2].',
        ),
      ],
    );
  }

  Future<void> refreshDaemon() async {
    final ok = await _api.checkHealth();
    if (!ok) {
      state = state.copyWith(daemonConnected: false);
      return;
    }
    final bootstrap = await _api.getJson('/v1/studio/bootstrap');
    final wsMap = bootstrap?['workspace'] as Map<String, dynamic>?;
    final agents = await _api.listAcpAgents();
    final approvals = await _api.listApprovals();
    final filesRes = await _api.listActiveWorkspaceFiles();
    final sessionsJson = await _api.getJson('/v1/studio/sessions');
    final liveSessions = (sessionsJson?['sessions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((m) => m['title'] as String? ?? '')
        .where((t) => t.isNotEmpty)
        .toList();

    // Clear offline demo sample messages once connected to live rago-daemon.
    final isOnlyDemoSeed = state.messages.isNotEmpty &&
        state.messages.every((m) => m.id == 'u1' || m.id == 'a1');

    state = state.copyWith(
      daemonConnected: true,
      workspaceName: wsMap?['name'] as String? ?? state.workspaceName,
      workspaceRootPath:
          filesRes?.rootPath ??
          (wsMap?['rootPath'] as String? ?? state.workspaceRootPath),
      workspaceFiles: filesRes?.entries ?? state.workspaceFiles,
      currentBrowsePath: filesRes?.currentPath ?? '',
      parentBrowsePath: filesRes?.parentPath,
      clearParentBrowsePath: filesRes?.parentPath == null,
      classification:
          wsMap?['classification'] as String? ?? state.classification,
      piiMaskedCount:
          (bootstrap?['piiMaskedCount'] as num?)?.toInt() ?? 0,
      sessionTitles:
          liveSessions.isNotEmpty ? liveSessions : state.sessionTitles,
      activeSessionTitle: isOnlyDemoSeed && liveSessions.isNotEmpty
          ? liveSessions.first
          : state.activeSessionTitle,
      messages: isOnlyDemoSeed ? const [] : state.messages,
      acpAgents: agents.isNotEmpty ? agents : state.acpAgents,
      pendingApprovals: approvals,
    );
    _subscribeApprovalsStream();
    unawaited(refreshSkillsAndPlugins());
    unawaited(refreshActiveAgentOptions());
  }

  Future<void> refreshSkillsAndPlugins() async {
    final data = await _api.getSkillsAndPlugins();
    if (data == null) return;
    final rawSkills = data['skills'] as List<dynamic>? ?? const [];
    final rawPlugins = data['plugins'] as List<dynamic>? ?? const [];
    final defPerm = data['defaultPermissionMode'] as String?;
    state = state.copyWith(
      permissionMode: defPerm ?? state.permissionMode,
      skills: rawSkills
          .whereType<Map<String, dynamic>>()
          .map(SkillEntryModel.fromJson)
          .toList(),
      plugins: rawPlugins
          .whereType<Map<String, dynamic>>()
          .map(PluginEntryModel.fromJson)
          .toList(),
    );
  }

  Future<void> refreshActiveAgentOptions({bool forceRefresh = false}) async {
    if (!state.daemonConnected) return;
    final agentId = state.activeAgentId;
    if (!agentId.startsWith('acp:')) return;
    final acpId = agentId.substring(4);
    final opts = await _api.getAcpRuntimeOptions(
      acpId,
      refresh: forceRefresh,
    );
    if (opts != null && opts.ok) {
      state = state.copyWith(
        agentOptions: opts,
        selectedModelId: state.selectedModelId.isEmpty
            ? opts.currentModel
            : state.selectedModelId,
        selectedThoughtLevel: state.selectedThoughtLevel.isEmpty
            ? opts.currentThoughtLevel
            : state.selectedThoughtLevel,
      );
    }
  }

  Future<void> toggleSkill(String skillId) async {
    final live = await _api.toggleSkill(skillId);
    state = state.copyWith(
      skills: [
        for (final s in state.skills)
          if (s.id == skillId) s.copyWith(enabled: live ?? !s.enabled) else s,
      ],
    );
  }

  Future<String?> readSkillMarkdown(String skillId) =>
      _api.readSkillContent(skillId);

  Future<void> togglePlugin(String pluginId) async {
    final live = await _api.togglePlugin(pluginId);
    state = state.copyWith(
      plugins: [
        for (final p in state.plugins)
          if (p.id == pluginId && !p.locked)
            p.copyWith(enabled: live ?? !p.enabled)
          else
            p,
      ],
    );
  }

  void setPermissionMode(String mode, {bool persistDefault = false}) {
    state = state.copyWith(
      permissionMode: mode,
      activeMode: mode == 'plan'
          ? 'plan'
          : (mode == 'default' ? 'ask' : 'code'),
    );
    if (persistDefault && state.daemonConnected) {
      unawaited(_api.setDefaultPermissionMode(mode));
    }
  }

  void setSelectedModel(String modelId) =>
      state = state.copyWith(selectedModelId: modelId);

  void setSelectedThoughtLevel(String level) =>
      state = state.copyWith(selectedThoughtLevel: level);

  Future<void> refreshWorkspaceFiles({String? path}) async {
    final target = path ?? state.currentBrowsePath;
    final filesRes = await _api.listActiveWorkspaceFiles(path: target);
    if (filesRes != null) {
      state = state.copyWith(
        workspaceRootPath: filesRes.rootPath,
        workspaceFiles: filesRes.entries,
        currentBrowsePath: filesRes.currentPath,
        parentBrowsePath: filesRes.parentPath,
        clearParentBrowsePath: filesRes.parentPath == null,
      );
    }
  }

  Future<void> openWorkspaceFile(String relativePath) async {
    state = state.copyWith(
      isLoadingFile: true,
      clearSelectedFileError: true,
    );
    if (!state.daemonConnected) {
      state = state.copyWith(
        isLoadingFile: false,
        selectedFileDoc: WorkspaceFileDocument(
          name: relativePath.split('/').last,
          relativePath: relativePath,
          extension: relativePath.contains('.')
              ? relativePath.split('.').last.toLowerCase()
              : 'md',
          kind: 'markdown',
          sizeBytes: 640,
          truncated: false,
          piiCount: 0,
          content:
              '# $relativePath (Xem thử ngoại tuyến)\n\n'
              '> [!NOTE]\n'
              '> Hãy khởi chạy `cargo run -p rago-daemon -- --no-auth --bind 127.0.0.1:8787` để đọc nội dung tệp thật từ đĩa cục bộ qua `WorkspaceJail`.\n',
          maskedContent:
              '# $relativePath (Xem thử ngoại tuyến)\n\nChưa kết nối rago-daemon.',
        ),
      );
      return;
    }
    final (doc, err) = await _api.readActiveWorkspaceFile(relativePath);
    state = state.copyWith(
      isLoadingFile: false,
      selectedFileDoc: doc,
      clearSelectedFileDoc: doc == null,
      selectedFileError: err,
      clearSelectedFileError: err == null,
    );
  }

  void toggleDarkMode() => state = state.copyWith(darkMode: !state.darkMode);
  void toggleLowPowerMode() =>
      state = state.copyWith(lowPowerMode: !state.lowPowerMode);
  void setOperatingMode(String mode) =>
      state = state.copyWith(operatingMode: mode);
  void setActiveAgent(String id) {
    state = state.copyWith(activeAgentId: id, selectedModelId: '');
    if (state.daemonConnected) {
      unawaited(refreshActiveAgentOptions());
    }
  }

  void setActiveMode(String mode) {
    final mappedPerm = switch (mode) {
      'plan' => 'plan',
      'ask' => 'default',
      _ => state.permissionMode == 'plan' ? 'default' : state.permissionMode,
    };
    state = state.copyWith(activeMode: mode, permissionMode: mappedPerm);
  }
  void setWorkspace({
    required String name,
    required String classification,
    String? rootPath,
  }) {
    final nextAgent = classification.toUpperCase().contains('MẬT')
        ? 'rago:on-prem'
        : state.activeAgentId;
    state = state.copyWith(
      workspaceName: name,
      workspaceRootPath: rootPath ?? state.workspaceRootPath,
      currentBrowsePath: '',
      clearParentBrowsePath: true,
      clearSelectedFileDoc: true,
      clearSelectedFileError: true,
      classification: classification,
      activeAgentId: nextAgent,
    );
    if (state.daemonConnected) {
      unawaited(refreshWorkspaceFiles(path: ''));
      unawaited(refreshSkillsAndPlugins());
    }
  }

  void selectSession(String title) =>
      state = state.copyWith(activeSessionTitle: title);

  void setComposerDraft(String draft) =>
      state = state.copyWith(composerDraft: draft);

  void clearComposerDraft() => state = state.copyWith(composerDraft: '');

  void setClassification(String label) {
    final nextAgent =
        label.toUpperCase().contains('MẬT') ? 'rago:on-prem' : state.activeAgentId;
    state = state.copyWith(classification: label, activeAgentId: nextAgent);
  }

  void selectCitation(int idx) => state = state.copyWith(selectedCitation: idx);
  void setShowMaskedSource(bool masked) =>
      state = state.copyWith(showMaskedSource: masked);

  Future<void> scanAcpAgents() async {
    state = state.copyWith(isScanning: true);
    if (state.daemonConnected) {
      final scanned = await _api.scanAcpAgents();
      if (scanned.isNotEmpty) {
        state = state.copyWith(acpAgents: scanned, isScanning: false);
        return;
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 350));
    state = state.copyWith(isScanning: false);
  }

  Future<void> testHandshake(String agentId) async {
    if (state.daemonConnected) {
      final res = await _api.testAcpHandshake(agentId);
      state = state.copyWith(lastHandshake: res);
      return;
    }
    state = state.copyWith(
      lastHandshake: AcpHandshakeResultModel(
        agentId: agentId,
        ok: true,
        latencyMs: 18,
        agentName: '$agentId-acp',
        agentVersion: '1.0.0',
      ),
    );
  }

  Future<void> decideApproval(
    String approvalId,
    String decision, {
    String decidedBy = 'desktop',
    String? feedback,
  }) async {
    if (state.daemonConnected) {
      await _api.decideApproval(
        approvalId: approvalId,
        decision: decision,
        decidedBy: decidedBy,
        feedback: feedback,
      );
    }
    final remaining =
        state.pendingApprovals.where((a) => a.id != approvalId).toList();
    state = state.copyWith(pendingApprovals: remaining);
  }

  Future<void> sendPrompt(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty || state.isSending) return;

    final userMsg = ChatEntry(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      role: 'user',
      text: trimmed,
    );
    final assistantId = 'a_${DateTime.now().millisecondsSinceEpoch + 1}';
    final placeholder = ChatEntry(
      id: assistantId,
      role: 'assistant',
      agentLabel: state.activeAgentId.replaceFirst('acp:', ''),
      text: '',
      isStreaming: true,
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg, placeholder],
      isSending: true,
    );

    if (!state.daemonConnected) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      const reply =
          'Đã nhận yêu cầu ở chế độ giao diện cục bộ (chưa kết nối `rago-daemon`). Khởi chạy `cargo run -p rago-daemon -- --no-auth` để stream trực tiếp qua AG-UI 1.0 & ACP [1].';
      _updateMessage(assistantId, (m) => m.copyWith(text: reply, isStreaming: false));
      state = state.copyWith(isSending: false);
      return;
    }

    final buffer = StringBuffer();
    final thinkingBuffer = StringBuffer();
    String? toolName;
    final toolStartTimes = <String, DateTime>{};

    // Fallback poll while waiting on a live agent run so HITL requests always
    // surface immediately even if browser SSE reconnects.
    final approvalPoller = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) async {
        final live = await _api.listApprovals();
        if (mounted) {
          state = state.copyWith(pendingApprovals: live);
        }
      },
    );

    try {
      final stream = _api.runAgUiStream(
        threadId: 'sess_01',
        runId: 'run_${DateTime.now().millisecondsSinceEpoch}',
        agentId: state.activeAgentId,
        classification: state.classification,
        prompt: trimmed,
        permissionMode: state.permissionMode,
        modelId: state.selectedModelId,
        thoughtLevel: state.selectedThoughtLevel,
      );
      await for (final evt in stream) {
        if (evt is AgUiThinkingDelta) {
          thinkingBuffer.write(evt.delta);
          final lines = thinkingBuffer
              .toString()
              .split('\n')
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty)
              .toList();
          if (lines.isNotEmpty) {
            _updateMessage(
              assistantId,
              (m) => m.copyWith(thinkingSteps: lines),
            );
          }
        } else if (evt is AgUiToolCallStart) {
          toolName = evt.toolCallName;
          toolStartTimes[evt.toolCallId] = DateTime.now();
          _updateMessage(
            assistantId,
            (m) => m.copyWith(toolName: toolName, toolCompleted: false),
          );
        } else if (evt is AgUiToolCallResult) {
          final started = toolStartTimes[evt.toolCallId];
          final durMs = started == null
              ? null
              : DateTime.now().difference(started).inMilliseconds;
          _updateMessage(
            assistantId,
            (m) => m.copyWith(
              toolOutput: evt.content,
              toolDurationMs: durMs,
              toolCompleted: true,
            ),
          );
        } else if (evt is AgUiTextDelta) {
          buffer.write(evt.delta);
          _updateMessage(
            assistantId,
            (m) => m.copyWith(text: buffer.toString(), toolCompleted: true),
          );
        } else if (evt is AgUiRunError) {
          buffer.write('\n\n> [!CAUTION]\n> **PolicyGate / Lỗi:** ${evt.message}');
          _updateMessage(
            assistantId,
            (m) => m.copyWith(
              text: buffer.toString(),
              isStreaming: false,
              toolCompleted: true,
            ),
          );
        } else if (evt is AgUiRunFinished) {
          _updateMessage(
            assistantId,
            (m) => m.copyWith(isStreaming: false, toolCompleted: true),
          );
        }
      }
    } catch (e) {
      _updateMessage(
        assistantId,
        (m) => m.copyWith(
          text: buffer.isEmpty
              ? '> [!CAUTION]\n> **Lỗi kết nối daemon:** $e'
              : '${buffer.toString()}\n\n> [!WARNING]\n> Luồng bị gián đoạn: $e',
          isStreaming: false,
          toolCompleted: true,
        ),
      );
    } finally {
      approvalPoller.cancel();
      _updateMessage(
        assistantId,
        (m) => m.copyWith(isStreaming: false, toolCompleted: true),
      );
      state = state.copyWith(isSending: false);
    }
  }

  void _updateMessage(String id, ChatEntry Function(ChatEntry) fn) {
    final updated = [
      for (final m in state.messages)
        if (m.id == id) fn(m) else m,
    ];
    state = state.copyWith(messages: updated);
  }
}

final studioProvider =
    StateNotifierProvider<StudioController, StudioState>((ref) {
  return StudioController();
});
