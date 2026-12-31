import 'package:http/http.dart' as http;
import 'sse_transport_io.dart'
    if (dart.library.js_interop) 'sse_transport_web.dart' as impl;

/// Platform-aware real-time SSE line stream:
/// - Native (`dart:io`): true chunked TCP streaming via `http.Client.send`.
/// - Web (Chrome/Safari/Firefox): real `fetch()` + `ReadableStream.getReader()` +
///   `AbortController` so SSE tokens arrive immediately (0ms XHR buffering) and
///   never leak HTTP/1.1 connection slots.
Stream<String> postSseLines({
  required http.Client client,
  required String url,
  required Map<String, String> headers,
  required String body,
}) =>
    impl.postSseLines(
      client: client,
      url: url,
      headers: headers,
      body: body,
    );

/// Platform-aware GET SSE line stream (returns empty stream on Web where
/// polling is preferred to preserve Chrome's 6 HTTP/1.1 connection slots).
bool get preferPollingForBackgroundApprovals =>
    impl.preferPollingForBackgroundApprovals;
