import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../agui/agui_events.dart';

class AcpAgentModel {
  const AcpAgentModel({
    required this.id,
    required this.displayName,
    required this.command,
    required this.args,
    required this.envAllowlist,
    required this.onPremVerified,
    required this.enabled,
    required this.description,
    this.detected = false,
    this.resolvedPath,
  });

  final String id;
  final String displayName;
  final String command;
  final List<String> args;
  final List<String> envAllowlist;
  final bool onPremVerified;
  final bool enabled;
  final String description;
  final bool detected;
  final String? resolvedPath;

  factory AcpAgentModel.fromJson(Map<String, dynamic> json) {
    return AcpAgentModel(
      id: json['id'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      command: json['command'] as String? ?? '',
      args: (json['args'] as List<dynamic>? ?? const []).cast<String>(),
      envAllowlist:
          (json['envAllowlist'] as List<dynamic>? ?? const []).cast<String>(),
      onPremVerified: json['onPremVerified'] as bool? ?? false,
      enabled: json['enabled'] as bool? ?? true,
      description: json['description'] as String? ?? '',
      detected: json['detected'] as bool? ?? false,
      resolvedPath: json['resolvedPath'] as String?,
    );
  }
}

class AcpHandshakeResultModel {
  const AcpHandshakeResultModel({
    required this.agentId,
    required this.ok,
    required this.latencyMs,
    this.agentName,
    this.agentVersion,
    this.error,
    this.stderrTail = const [],
  });

  final String agentId;
  final bool ok;
  final int latencyMs;
  final String? agentName;
  final String? agentVersion;
  final String? error;
  final List<String> stderrTail;

  factory AcpHandshakeResultModel.fromJson(Map<String, dynamic> json) {
    final info = json['agentInfo'] as Map<String, dynamic>?;
    return AcpHandshakeResultModel(
      agentId: json['agentId'] as String? ?? '',
      ok: json['ok'] as bool? ?? false,
      latencyMs: (json['latencyMs'] as num?)?.toInt() ?? 0,
      agentName: info?['name'] as String?,
      agentVersion: info?['version'] as String?,
      error: json['error'] as String?,
      stderrTail:
          (json['stderrTail'] as List<dynamic>? ?? const []).cast<String>(),
    );
  }
}

class PendingApprovalModel {
  const PendingApprovalModel({
    required this.id,
    required this.sessionId,
    required this.agentId,
    required this.actionKind,
    required this.toolName,
    required this.title,
    required this.summary,
    required this.policyNotice,
    required this.riskLevel,
    this.commandPreview,
    this.diffPath,
    this.unifiedDiff,
    this.addedLines = 0,
    this.removedLines = 0,
  });

  final String id;
  final String sessionId;
  final String agentId;
  final String actionKind;
  final String toolName;
  final String title;
  final String summary;
  final String policyNotice;
  final String riskLevel;
  final String? commandPreview;
  final String? diffPath;
  final String? unifiedDiff;
  final int addedLines;
  final int removedLines;

  factory PendingApprovalModel.fromJson(Map<String, dynamic> json) {
    final diff = json['diffPreview'] as Map<String, dynamic>?;
    final stats = diff?['stats'] as Map<String, dynamic>?;
    return PendingApprovalModel(
      id: json['id'] as String? ?? '',
      sessionId: json['sessionId'] as String? ?? '',
      agentId: json['agentId'] as String? ?? '',
      actionKind: json['actionKind'] as String? ?? 'acp_permission',
      toolName: json['toolName'] as String? ?? '',
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      policyNotice: json['policyNotice'] as String? ?? '',
      riskLevel: json['riskLevel'] as String? ?? 'medium',
      commandPreview: json['commandPreview'] as String?,
      diffPath: diff?['path'] as String?,
      unifiedDiff: diff?['unifiedDiff'] as String?,
      addedLines: (stats?['addedLines'] as num?)?.toInt() ?? 0,
      removedLines: (stats?['removedLines'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Unified HTTP + AG-UI 1.0 SSE client connecting both Flutter Desktop (loopback)
/// and Flutter Mobile Companion (Tailscale/Cloudflare Tunnel) to `rago-daemon`.
class StudioApiClient {
  StudioApiClient({
    required this.baseUrl,
    this.authToken,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  final String baseUrl;
  final String? authToken;
  final http.Client _client;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (authToken != null && authToken!.isNotEmpty)
          'Authorization': 'Bearer $authToken',
      };

  Future<bool> checkHealth() async {
    try {
      final resp = await _client
          .get(Uri.parse('$baseUrl/healthz'))
          .timeout(const Duration(seconds: 2));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<AcpAgentModel>> listAcpAgents() async {
    final resp = await _client.get(
      Uri.parse('$baseUrl/v1/studio/acp-agents'),
      headers: _headers,
    );
    if (resp.statusCode != 200) return const [];
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = data['agents'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AcpAgentModel.fromJson)
        .toList();
  }

  Future<List<AcpAgentModel>> scanAcpAgents() async {
    final resp = await _client.post(
      Uri.parse('$baseUrl/v1/studio/acp-agents/scan'),
      headers: _headers,
    );
    if (resp.statusCode != 200) return const [];
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = data['agents'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AcpAgentModel.fromJson)
        .toList();
  }

  Future<AcpHandshakeResultModel> testAcpHandshake(String agentId) async {
    final resp = await _client.post(
      Uri.parse('$baseUrl/v1/studio/acp-agents/$agentId/test'),
      headers: _headers,
    );
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return AcpHandshakeResultModel.fromJson(data);
  }

  Future<List<PendingApprovalModel>> listApprovals() async {
    final resp = await _client.get(
      Uri.parse('$baseUrl/v1/studio/approvals'),
      headers: _headers,
    );
    if (resp.statusCode != 200) return const [];
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = data['approvals'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(PendingApprovalModel.fromJson)
        .toList();
  }

  Future<bool> decideApproval({
    required String approvalId,
    required String decision,
    String decidedBy = 'desktop',
    String? feedback,
  }) async {
    final resp = await _client.post(
      Uri.parse('$baseUrl/v1/studio/approvals/$approvalId/decide'),
      headers: _headers,
      body: jsonEncode({
        'decision': decision,
        'decidedBy': decidedBy,
        if (feedback != null && feedback.isNotEmpty) 'feedback': feedback,
      }),
    );
    return resp.statusCode == 200;
  }

  /// Streams AG-UI 1.0 SSE events from `POST /v1/ag-ui` for both Rago Agents
  /// (`rago:on-prem`) and External ACP Agents (`acp:agy`, `acp:pi-acp`, `acp:claude-agent-acp`).
  Stream<AgUiWireEvent> runAgUiStream({
    required String threadId,
    required String runId,
    required String agentId,
    required String classification,
    required String prompt,
  }) async* {
    final req = http.Request('POST', Uri.parse('$baseUrl/v1/ag-ui'));
    req.headers.addAll(_headers);
    req.headers['Accept'] = 'text/event-stream';
    req.body = jsonEncode({
      'threadId': threadId,
      'runId': runId,
      'state': {},
      'messages': [
        {
          'id': 'msg_${DateTime.now().millisecondsSinceEpoch}',
          'role': 'user',
          'content': prompt,
        }
      ],
      'tools': [],
      'context': [],
      'forwardedProps': {
        'agentId': agentId,
        'classification': classification,
      },
    });

    final streamed = await _client.send(req);
    if (streamed.statusCode >= 400) {
      final errBody = await streamed.stream.bytesToString();
      yield AgUiRunError(
        message: errBody.isNotEmpty
            ? errBody
            : 'Yêu cầu bị từ chối (HTTP ${streamed.statusCode})',
        code: 'http_${streamed.statusCode}',
      );
      return;
    }

    await for (final line
        in streamed.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      final evt = AgUiWireEvent.tryParseSseLine(line);
      if (evt != null) {
        yield evt;
      }
    }
  }

  /// Phase 3 & Phase 4 JSON helper for live Governance / Vault / Audit / Kill Switch sync.
  Future<Map<String, dynamic>?> postJson(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl$path'),
            headers: _headers,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(const Duration(seconds: 3));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        if (resp.body.isEmpty) return <String, dynamic>{};
        final decoded = jsonDecode(resp.body);
        return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> getJson(String path) async {
    try {
      final resp = await _client
          .get(Uri.parse('$baseUrl$path'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final decoded = jsonDecode(resp.body);
        return decoded is Map<String, dynamic> ? decoded : null;
      }
    } catch (_) {}
    return null;
  }

  Future<String?> getText(String path) async {
    try {
      final resp = await _client
          .get(Uri.parse('$baseUrl$path'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return resp.body;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> triggerKillSwitch() =>
      postJson('/v1/studio/kill-switch');

  /// Subscribes to cross-device real-time HITL approvals SSE stream (`GET /v1/studio/approvals/stream`).
  /// Yields parsed JSON event maps (`{"type":"created","approval":...}` / `{"type":"resolved",...}`).
  Stream<Map<String, dynamic>> streamApprovals() async* {
    final req = http.Request(
      'GET',
      Uri.parse('$baseUrl/v1/studio/approvals/stream'),
    );
    req.headers.addAll(_headers);
    req.headers['Accept'] = 'text/event-stream';

    final streamed = await _client.send(req);
    if (streamed.statusCode != 200) return;

    await for (final line
        in streamed.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      final trimmed = line.trim();
      if (!trimmed.startsWith('data:')) continue;
      final payload = trimmed.substring(5).trim();
      if (payload.isEmpty) continue;
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map<String, dynamic>) {
          yield decoded;
        }
      } catch (_) {}
    }
  }
}
