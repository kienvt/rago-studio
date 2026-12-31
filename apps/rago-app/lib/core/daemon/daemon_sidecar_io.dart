import 'dart:async';
import 'dart:convert';
import 'dart:io';

export 'daemon_sidecar_stub.dart' show DaemonBootstrapHandle;
import 'daemon_sidecar_stub.dart' show DaemonBootstrapHandle;

/// Native Desktop (`macOS` / `Windows` / `Linux`) sidecar launcher for `rago-daemon --local`.
/// Spawns `rago-daemon` on an ephemeral loopback port (`127.0.0.1:0`), parses the
/// single-line `rago_daemon_ready` JSON handshake, and tears down cleanly on app exit.
class DaemonSidecarLauncher {
  Process? _process;

  Future<DaemonBootstrapHandle?> startLocalSidecar({
    String? executablePath,
    String? workspacePath,
  }) async {
    if (!(Platform.isMacOS || Platform.isLinux || Platform.isWindows)) {
      return null;
    }
    final bin = executablePath ?? _resolveBundledOrWorkspaceBinary();
    if (bin == null) return null;

    final args = <String>[
      '--local',
      if (workspacePath != null && workspacePath.isNotEmpty) ...[
        '--workspace',
        workspacePath,
      ],
    ];

    try {
      final proc = await Process.start(bin, args);
      _process = proc;

      final completer = Completer<DaemonBootstrapHandle?>();
      late final StreamSubscription<String> sub;
      sub = proc.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
        (line) {
          final handle = DaemonBootstrapHandle.tryParseStdoutLine(line);
          if (handle != null && !completer.isCompleted) {
            completer.complete(handle);
            sub.cancel();
          }
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(null);
        },
      );

      // Drain stderr so child process never blocks on full pipe buffer
      proc.stderr.drain<void>();

      return await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          sub.cancel();
          return null;
        },
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> stop() async {
    final proc = _process;
    _process = null;
    if (proc != null) {
      proc.kill(ProcessSignal.sigterm);
    }
  }

  String? _resolveBundledOrWorkspaceBinary() {
    final ext = Platform.isWindows ? '.exe' : '';
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = <String>[
      '$exeDir/rago-daemon$ext',
      '../../target/release/rago-daemon$ext',
      '../../target/debug/rago-daemon$ext',
      'target/release/rago-daemon$ext',
      'target/debug/rago-daemon$ext',
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return null;
  }
}
