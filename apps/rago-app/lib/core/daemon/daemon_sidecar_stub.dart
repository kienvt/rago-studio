import 'dart:convert';

/// Parsed JSON handshake emitted by `rago-daemon --local` on stdout:
/// `{"event":"rago_daemon_ready","url":"http://127.0.0.1:xxxxx","port":...,"token":"rago_...","pid":...}`
class DaemonBootstrapHandle {
  const DaemonBootstrapHandle({
    required this.url,
    required this.port,
    this.token,
    this.pid,
  });

  final String url;
  final int port;
  final String? token;
  final int? pid;

  static DaemonBootstrapHandle? tryParseStdoutLine(String line) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('{')) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['event'] != 'rago_daemon_ready') return null;
      final url = decoded['url'] as String?;
      final port = (decoded['port'] as num?)?.toInt();
      if (url == null || url.isEmpty || port == null) return null;
      return DaemonBootstrapHandle(
        url: url,
        port: port,
        token: decoded['token'] as String?,
        pid: (decoded['pid'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Web / Mobile stub: cannot spawn local native processes, so returns null and
/// falls back to the configured loopback / Tailscale daemon URL.
class DaemonSidecarLauncher {
  Future<DaemonBootstrapHandle?> startLocalSidecar({
    String? executablePath,
    String? workspacePath,
  }) async =>
      null;

  Future<void> stop() async {}
}
