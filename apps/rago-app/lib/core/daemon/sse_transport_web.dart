import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:http/http.dart' as http;

/// On Web browsers (HTTP/1.1 6-connection limit per origin), use lightweight
/// polling for background approvals instead of holding an infinite SSE socket.
bool get preferPollingForBackgroundApprovals => true;

/// Real-time Fetch `ReadableStream` SSE transport for Flutter Web.
/// Streams every `data:` line the millisecond `rago-daemon` flushes it (unlike
/// `package:http` `BrowserClient` which buffers the entire XHR until EOF).
Stream<String> postSseLines({
  required http.Client client,
  required String url,
  required Map<String, String> headers,
  required String body,
}) async* {
  final abortCtor = globalContext['AbortController'] as JSFunction?;
  final abortCtrl = abortCtor?.callAsConstructor<JSObject>();

  final jsHeaders = JSObject();
  for (final entry in headers.entries) {
    jsHeaders[entry.key] = entry.value.toJS;
  }
  jsHeaders['Accept'] = 'text/event-stream'.toJS;

  final init = JSObject();
  init['method'] = 'POST'.toJS;
  init['headers'] = jsHeaders;
  init['body'] = body.toJS;
  if (abortCtrl != null) {
    init['signal'] = abortCtrl['signal'];
  }

  JSObject? reader;
  try {
    final fetchPromise =
        globalContext.callMethod<JSPromise<JSObject>>('fetch'.toJS, url.toJS, init);
    final resp = await fetchPromise.toDart;
    final status = (resp['status'] as JSNumber?)?.toDartInt ?? 0;
    if (status >= 400) {
      final textPromise = resp.callMethod<JSPromise<JSString>>('text'.toJS);
      final errBody = (await textPromise.toDart).toDart;
      throw HttpSseException(statusCode: status, body: errBody);
    }

    final streamBody = resp['body'] as JSObject?;
    if (streamBody == null) return;

    reader = streamBody.callMethod<JSObject>('getReader'.toJS);
    final carry = StringBuffer();

    while (true) {
      final readPromise = reader.callMethod<JSPromise<JSObject>>('read'.toJS);
      final result = await readPromise.toDart;
      final done = (result['done'] as JSBoolean?)?.toDart ?? true;
      final value = result['value'];

      if (value != null && !value.isUndefinedOrNull) {
        final bytes = (value as JSUint8Array).toDart;
        carry.write(utf8.decode(bytes, allowMalformed: true));
        final current = carry.toString();
        final lines = current.split('\n');
        carry.clear();
        // Keep trailing incomplete line fragment in carry buffer.
        for (int i = 0; i < lines.length - 1; i++) {
          yield lines[i].replaceAll('\r', '');
        }
        carry.write(lines.last);
      }

      if (done) {
        final rem = carry.toString().replaceAll('\r', '');
        if (rem.isNotEmpty) {
          yield rem;
        }
        break;
      }
    }
  } finally {
    try {
      reader?.callMethod<JSAny?>('cancel'.toJS);
    } catch (_) {}
    try {
      abortCtrl?.callMethod<JSAny?>('abort'.toJS);
    } catch (_) {}
  }
}

class HttpSseException implements Exception {
  const HttpSseException({required this.statusCode, required this.body});
  final int statusCode;
  final String body;
}
