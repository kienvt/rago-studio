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

class AcpConfigOptionChoice {
  const AcpConfigOptionChoice({
    required this.value,
    required this.name,
    this.description = '',
  });

  final String value;
  final String name;
  final String description;

  factory AcpConfigOptionChoice.fromJson(Map<String, dynamic> json) {
    return AcpConfigOptionChoice(
      value: (json['value'] ?? json['modelId'] ?? json['id'] ?? '') as String,
      name: (json['name'] ?? json['value'] ?? '') as String,
      description: json['description'] as String? ?? '',
    );
  }
}

class AcpRuntimeOptionsModel {
  const AcpRuntimeOptionsModel({
    required this.agentId,
    required this.ok,
    this.currentModel = '',
    this.models = const [],
    this.currentThoughtLevel = 'high',
    this.thoughtLevels = const [],
    this.currentMode = 'default',
    this.modes = const [],
    this.error,
  });

  final String agentId;
  final bool ok;
  final String currentModel;
  final List<AcpConfigOptionChoice> models;
  final String currentThoughtLevel;
  final List<AcpConfigOptionChoice> thoughtLevels;
  final String currentMode;
  final List<AcpConfigOptionChoice> modes;
  final String? error;

  factory AcpRuntimeOptionsModel.fromJson(Map<String, dynamic> json) {
    final configList =
        (json['configOptions'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();

    String curModel = '';
    List<AcpConfigOptionChoice> models = const [];
    String curThought = 'high';
    List<AcpConfigOptionChoice> thoughts = const [];
    String curMode = 'default';
    List<AcpConfigOptionChoice> modes = const [];

    for (final cfg in configList) {
      final id = cfg['id'] as String? ?? '';
      final cur = cfg['currentValue'] as String? ?? '';
      final opts = (cfg['options'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AcpConfigOptionChoice.fromJson)
          .toList();
      if (id == 'model') {
        curModel = cur;
        models = opts;
      } else if (id == 'thought_level') {
        curThought = cur;
        thoughts = opts;
      } else if (id == 'mode') {
        curMode = cur;
        modes = opts;
      }
    }

    if (models.isEmpty && json['models'] is Map<String, dynamic>) {
      final mMap = json['models'] as Map<String, dynamic>;
      curModel = mMap['currentModelId'] as String? ?? '';
      models = (mMap['availableModels'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AcpConfigOptionChoice.fromJson)
          .toList();
    }

    return AcpRuntimeOptionsModel(
      agentId: json['agentId'] as String? ?? '',
      ok: json['ok'] as bool? ?? false,
      currentModel: curModel,
      models: models,
      currentThoughtLevel: curThought,
      thoughtLevels: thoughts,
      currentMode: curMode,
      modes: modes,
      error: json['error'] as String?,
    );
  }
}

class SkillEntryModel {
  const SkillEntryModel({
    required this.id,
    required this.name,
    required this.description,
    required this.scope,
    required this.path,
    required this.enabled,
    required this.contentPreview,
  });

  final String id;
  final String name;
  final String description;
  final String scope; // 'workspace' | 'user' | 'builtin'
  final String path;
  final bool enabled;
  final String contentPreview;

  SkillEntryModel copyWith({bool? enabled}) => SkillEntryModel(
        id: id,
        name: name,
        description: description,
        scope: scope,
        path: path,
        enabled: enabled ?? this.enabled,
        contentPreview: contentPreview,
      );

  factory SkillEntryModel.fromJson(Map<String, dynamic> json) {
    return SkillEntryModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      scope: json['scope'] as String? ?? 'workspace',
      path: json['path'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? false,
      contentPreview: json['contentPreview'] as String? ?? '',
    );
  }
}

class PluginEntryModel {
  const PluginEntryModel({
    required this.id,
    required this.name,
    required this.category,
    required this.version,
    required this.description,
    required this.enabled,
    required this.locked,
    required this.status,
  });

  final String id;
  final String name;
  final String category;
  final String version;
  final String description;
  final bool enabled;
  final bool locked;
  final String status;

  PluginEntryModel copyWith({bool? enabled}) => PluginEntryModel(
        id: id,
        name: name,
        category: category,
        version: version,
        description: description,
        enabled: enabled ?? this.enabled,
        locked: locked,
        status: status,
      );

  factory PluginEntryModel.fromJson(Map<String, dynamic> json) {
    return PluginEntryModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? '',
      version: json['version'] as String? ?? '0.4.0',
      description: json['description'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      locked: json['locked'] as bool? ?? false,
      status: json['status'] as String? ?? '',
    );
  }
}

class WorkspaceFileEntry {
  const WorkspaceFileEntry({
    required this.name,
    required this.relativePath,
    required this.path,
    required this.isDir,
    required this.sizeBytes,
    this.extension = '',
  });

  final String name;
  final String relativePath;
  final String path;
  final bool isDir;
  final int sizeBytes;
  final String extension;

  factory WorkspaceFileEntry.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String? ?? '';
    return WorkspaceFileEntry(
      name: name,
      relativePath: json['relativePath'] as String? ?? name,
      path: json['path'] as String? ?? '',
      isDir: json['isDir'] as bool? ?? false,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      extension: json['extension'] as String? ?? '',
    );
  }
}

class ActiveWorkspaceFilesResult {
  const ActiveWorkspaceFilesResult({
    required this.rootPath,
    required this.currentPath,
    this.parentPath,
    required this.exists,
    required this.entries,
  });

  final String rootPath;
  final String currentPath;
  final String? parentPath;
  final bool exists;
  final List<WorkspaceFileEntry> entries;
}

class WorkspaceFileDocument {
  const WorkspaceFileDocument({
    required this.name,
    required this.relativePath,
    required this.extension,
    required this.kind,
    required this.sizeBytes,
    required this.truncated,
    required this.piiCount,
    required this.content,
    required this.maskedContent,
    this.imageBase64,
  });

  final String name;
  final String relativePath;
  final String extension;
  final String kind; // 'markdown' | 'code' | 'text' | 'image' | 'pdf' | 'binary'
  final int sizeBytes;
  final bool truncated;
  final int piiCount;
  final String content;
  final String maskedContent;
  final String? imageBase64;

  factory WorkspaceFileDocument.fromJson(Map<String, dynamic> json) {
    return WorkspaceFileDocument(
      name: json['name'] as String? ?? '',
      relativePath: json['relativePath'] as String? ?? '',
      extension: json['extension'] as String? ?? '',
      kind: json['kind'] as String? ?? 'text',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      truncated: json['truncated'] as bool? ?? false,
      piiCount: (json['piiCount'] as num?)?.toInt() ?? 0,
      content: json['content'] as String? ?? '',
      maskedContent: json['maskedContent'] as String? ?? '',
      imageBase64: json['imageBase64'] as String?,
    );
  }
}

class ApiCallResult {
  const ApiCallResult({this.data, this.errorMessage, required this.ok});

  final Map<String, dynamic>? data;
  final String? errorMessage;
  final bool ok;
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
    String? permissionMode,
    String? modelId,
    String? thoughtLevel,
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
        if (permissionMode != null && permissionMode.isNotEmpty)
          'permissionMode': permissionMode,
        if (modelId != null && modelId.isNotEmpty) 'modelId': modelId,
        if (thoughtLevel != null && thoughtLevel.isNotEmpty)
          'thoughtLevel': thoughtLevel,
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

  Future<ApiCallResult> postJsonResult(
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
          .timeout(const Duration(seconds: 4));
      final decoded = resp.body.isEmpty ? <String, dynamic>{} : jsonDecode(resp.body);
      final map = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return ApiCallResult(ok: true, data: map);
      }
      final errObj = map['error'];
      final msg = errObj is Map<String, dynamic>
          ? (errObj['message'] as String? ?? 'HTTP ${resp.statusCode}')
          : 'HTTP ${resp.statusCode}';
      return ApiCallResult(ok: false, errorMessage: msg);
    } catch (_) {
      return const ApiCallResult(ok: false, errorMessage: null);
    }
  }

  Future<ApiCallResult> patchJsonResult(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final resp = await _client
          .patch(
            Uri.parse('$baseUrl$path'),
            headers: _headers,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(const Duration(seconds: 4));
      final decoded = resp.body.isEmpty ? <String, dynamic>{} : jsonDecode(resp.body);
      final map = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return ApiCallResult(ok: true, data: map);
      }
      final errObj = map['error'];
      final msg = errObj is Map<String, dynamic>
          ? (errObj['message'] as String? ?? 'HTTP ${resp.statusCode}')
          : 'HTTP ${resp.statusCode}';
      return ApiCallResult(ok: false, errorMessage: msg);
    } catch (_) {
      return const ApiCallResult(ok: false, errorMessage: null);
    }
  }

  Future<ActiveWorkspaceFilesResult?> listActiveWorkspaceFiles({
    String path = '',
  }) async {
    final query = path.trim().isEmpty
        ? ''
        : '?path=${Uri.encodeQueryComponent(path.trim())}';
    final data = await getJson('/v1/studio/workspaces/active/files$query');
    if (data == null) return null;
    final raw = data['entries'] as List<dynamic>? ?? const [];
    return ActiveWorkspaceFilesResult(
      rootPath: data['rootPath'] as String? ?? '',
      currentPath: data['currentPath'] as String? ?? '',
      parentPath: data['parentPath'] as String?,
      exists: data['exists'] as bool? ?? false,
      entries: raw
          .whereType<Map<String, dynamic>>()
          .map(WorkspaceFileEntry.fromJson)
          .toList(),
    );
  }

  Future<(WorkspaceFileDocument?, String?)> readActiveWorkspaceFile(
    String relativePath,
  ) async {
    try {
      final resp = await _client
          .get(
            Uri.parse(
              '$baseUrl/v1/studio/workspaces/active/file?path=${Uri.encodeQueryComponent(relativePath)}',
            ),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 6));
      final decoded =
          resp.body.isEmpty ? <String, dynamic>{} : jsonDecode(resp.body);
      final map =
          decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return (WorkspaceFileDocument.fromJson(map), null);
      }
      final errObj = map['error'];
      final msg = errObj is Map<String, dynamic>
          ? (errObj['message'] as String? ?? 'HTTP ${resp.statusCode}')
          : 'HTTP ${resp.statusCode}';
      return (null, msg);
    } catch (e) {
      return (null, 'Không thể kết nối rago-daemon để đọc tệp ($e)');
    }
  }

  Future<AcpRuntimeOptionsModel?> getAcpRuntimeOptions(
    String agentId, {
    bool refresh = false,
  }) async {
    try {
      final resp = await _client
          .get(
            Uri.parse(
              '$baseUrl/v1/studio/acp-agents/$agentId/options${refresh ? "?refresh=true" : ""}',
            ),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map<String, dynamic>) {
          return AcpRuntimeOptionsModel.fromJson(decoded);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> getSkillsAndPlugins() =>
      getJson('/v1/studio/skills-plugins');

  Future<bool?> toggleSkill(String skillId) async {
    final res = await postJson(
      '/v1/studio/skills/${Uri.encodeComponent(skillId)}/toggle',
    );
    return res?['enabled'] as bool?;
  }

  Future<String?> readSkillContent(String skillId) async {
    final res = await getJson(
      '/v1/studio/skills/${Uri.encodeComponent(skillId)}/content',
    );
    return res?['content'] as String?;
  }

  Future<bool?> togglePlugin(String pluginId) async {
    final res = await postJson(
      '/v1/studio/plugins/${Uri.encodeComponent(pluginId)}/toggle',
    );
    return res?['enabled'] as bool?;
  }

  Future<String?> setDefaultPermissionMode(String mode) async {
    try {
      final resp = await _client
          .put(
            Uri.parse('$baseUrl/v1/studio/permissions/default'),
            headers: _headers,
            body: jsonEncode({'permissionMode': mode}),
          )
          .timeout(const Duration(seconds: 3));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map<String, dynamic>) {
          return decoded['defaultPermissionMode'] as String?;
        }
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
