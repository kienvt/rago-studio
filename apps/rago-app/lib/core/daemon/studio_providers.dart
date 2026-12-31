import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'daemon_sidecar.dart';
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
    this.toolDurationMs,
    this.isStreaming = false,
  });

  final String id;
  final String role; // 'user' | 'assistant'
  final String text;
  final String? agentLabel;
  final List<String> thinkingSteps;
  final String? toolName;
  final int? toolDurationMs;
  final bool isStreaming;

  ChatEntry copyWith({
    String? text,
    List<String>? thinkingSteps,
    String? toolName,
    int? toolDurationMs,
    bool? isStreaming,
  }) {
    return ChatEntry(
      id: id,
      role: role,
      text: text ?? this.text,
      agentLabel: agentLabel,
      thinkingSteps: thinkingSteps ?? this.thinkingSteps,
      toolName: toolName ?? this.toolName,
      toolDurationMs: toolDurationMs ?? this.toolDurationMs,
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
    this.activeSessionTitle = 'Rà soát hồ sơ Luật AI 134',
    this.composerDraft = '',
    this.classification = 'NỘI BỘ',
    this.activeAgentId = 'acp:agy',
    this.activeMode = 'plan',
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
  final String activeSessionTitle;
  final String composerDraft;
  final String classification;
  final String activeAgentId;
  final String activeMode;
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
    String? activeSessionTitle,
    String? composerDraft,
    String? classification,
    String? activeAgentId,
    String? activeMode,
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
      activeSessionTitle: activeSessionTitle ?? this.activeSessionTitle,
      composerDraft: composerDraft ?? this.composerDraft,
      classification: classification ?? this.classification,
      activeAgentId: activeAgentId ?? this.activeAgentId,
      activeMode: activeMode ?? this.activeMode,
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
          final id = evt['id'] as String?;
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
    unawaited(_sidecar.stop());
    super.dispose();
  }

  static StudioState _seedInitialState() {
    return const StudioState(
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
    final agents = await _api.listAcpAgents();
    final approvals = await _api.listApprovals();
    state = state.copyWith(
      daemonConnected: true,
      acpAgents: agents.isNotEmpty ? agents : state.acpAgents,
      pendingApprovals: approvals.isNotEmpty ? approvals : state.pendingApprovals,
    );
    _subscribeApprovalsStream();
  }

  void toggleDarkMode() => state = state.copyWith(darkMode: !state.darkMode);
  void toggleLowPowerMode() =>
      state = state.copyWith(lowPowerMode: !state.lowPowerMode);
  void setOperatingMode(String mode) =>
      state = state.copyWith(operatingMode: mode);
  void setActiveAgent(String id) => state = state.copyWith(activeAgentId: id);
  void setActiveMode(String mode) => state = state.copyWith(activeMode: mode);
  void setWorkspace({required String name, required String classification}) {
    final nextAgent = classification.toUpperCase().contains('MẬT')
        ? 'rago:on-prem'
        : state.activeAgentId;
    state = state.copyWith(
      workspaceName: name,
      classification: classification,
      activeAgentId: nextAgent,
    );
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
    final thinking = <String>[];
    String? toolName;

    try {
      final stream = _api.runAgUiStream(
        threadId: 'sess_01',
        runId: 'run_${DateTime.now().millisecondsSinceEpoch}',
        agentId: state.activeAgentId,
        classification: state.classification,
        prompt: trimmed,
      );
      await for (final evt in stream) {
        if (evt is AgUiThinkingDelta) {
          thinking.add(evt.delta.trim());
          _updateMessage(
            assistantId,
            (m) => m.copyWith(thinkingSteps: List.of(thinking)),
          );
        } else if (evt is AgUiToolCallStart) {
          toolName = evt.toolCallName;
          _updateMessage(assistantId, (m) => m.copyWith(toolName: toolName));
        } else if (evt is AgUiTextDelta) {
          buffer.write(evt.delta);
          _updateMessage(
            assistantId,
            (m) => m.copyWith(text: buffer.toString()),
          );
        } else if (evt is AgUiRunError) {
          buffer.write('\n[PolicyGate / Lỗi] ${evt.message}');
          _updateMessage(
            assistantId,
            (m) => m.copyWith(text: buffer.toString(), isStreaming: false),
          );
        } else if (evt is AgUiRunFinished) {
          _updateMessage(assistantId, (m) => m.copyWith(isStreaming: false));
        }
      }
    } catch (e) {
      _updateMessage(
        assistantId,
        (m) => m.copyWith(text: 'Lỗi kết nối daemon: $e', isStreaming: false),
      );
    } finally {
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
