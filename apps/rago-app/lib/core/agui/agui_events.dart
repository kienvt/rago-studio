import 'dart:convert';

/// AG-UI 1.0 Streaming Event wire parser matching `rago-agui` (`SCREAMING_SNAKE_CASE`
/// discriminator `"type"` + `camelCase` fields).
sealed class AgUiWireEvent {
  const AgUiWireEvent();

  factory AgUiWireEvent.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] as String? ?? '').toUpperCase();
    switch (type) {
      case 'RUN_STARTED':
        return AgUiRunStarted(
          threadId: json['threadId'] as String? ?? '',
          runId: json['runId'] as String? ?? '',
        );
      case 'RUN_FINISHED':
        return AgUiRunFinished(
          threadId: json['threadId'] as String? ?? '',
          runId: json['runId'] as String? ?? '',
          outcome: json['outcome'] as String?,
        );
      case 'RUN_ERROR':
        return AgUiRunError(
          message: json['message'] as String? ?? 'Unknown AG-UI error',
          code: json['code'] as String?,
        );
      case 'REASONING_MESSAGE_CONTENT':
      case 'THINKING_TEXT_MESSAGE_CONTENT':
        return AgUiThinkingDelta(delta: json['delta'] as String? ?? '');
      case 'TEXT_MESSAGE_CONTENT':
        return AgUiTextDelta(
          messageId: json['messageId'] as String? ?? '',
          delta: json['delta'] as String? ?? '',
        );
      case 'TOOL_CALL_START':
        return AgUiToolCallStart(
          toolCallId: json['toolCallId'] as String? ?? '',
          toolCallName: json['toolCallName'] as String? ?? '',
        );
      case 'TOOL_CALL_RESULT':
        return AgUiToolCallResult(
          toolCallId: json['toolCallId'] as String? ?? '',
          content: json['content'] as String? ?? '',
        );
      case 'CUSTOM':
        return AgUiCustomEvent(
          name: json['name'] as String? ?? '',
          value: json['value'],
        );
      default:
        return AgUiUnknownEvent(type: type, raw: json);
    }
  }

  /// Parses a raw SSE `data: ...` line into an [AgUiWireEvent], returning null for
  /// comments, keep-alives, or empty lines.
  static AgUiWireEvent? tryParseSseLine(String line) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('data:')) return null;
    final payload = trimmed.substring(5).trim();
    if (payload.isEmpty || payload == '[DONE]') return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        return AgUiWireEvent.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}

class AgUiRunStarted extends AgUiWireEvent {
  const AgUiRunStarted({required this.threadId, required this.runId});
  final String threadId;
  final String runId;
}

class AgUiRunFinished extends AgUiWireEvent {
  const AgUiRunFinished({
    required this.threadId,
    required this.runId,
    this.outcome,
  });
  final String threadId;
  final String runId;
  final String? outcome;
}

class AgUiRunError extends AgUiWireEvent {
  const AgUiRunError({required this.message, this.code});
  final String message;
  final String? code;
}

class AgUiThinkingDelta extends AgUiWireEvent {
  const AgUiThinkingDelta({required this.delta});
  final String delta;
}

class AgUiTextDelta extends AgUiWireEvent {
  const AgUiTextDelta({required this.messageId, required this.delta});
  final String messageId;
  final String delta;
}

class AgUiToolCallStart extends AgUiWireEvent {
  const AgUiToolCallStart({
    required this.toolCallId,
    required this.toolCallName,
  });
  final String toolCallId;
  final String toolCallName;
}

class AgUiToolCallResult extends AgUiWireEvent {
  const AgUiToolCallResult({
    required this.toolCallId,
    required this.content,
  });
  final String toolCallId;
  final String content;
}

class AgUiCustomEvent extends AgUiWireEvent {
  const AgUiCustomEvent({required this.name, required this.value});
  final String name;
  final dynamic value;
}

class AgUiUnknownEvent extends AgUiWireEvent {
  const AgUiUnknownEvent({required this.type, required this.raw});
  final String type;
  final Map<String, dynamic> raw;
}
