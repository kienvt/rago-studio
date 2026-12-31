import 'dart:convert';
import 'package:http/http.dart' as http;

bool get preferPollingForBackgroundApprovals => false;

Stream<String> postSseLines({
  required http.Client client,
  required String url,
  required Map<String, String> headers,
  required String body,
}) async* {
  final req = http.Request('POST', Uri.parse(url));
  req.headers.addAll(headers);
  req.headers['Accept'] = 'text/event-stream';
  req.body = body;

  final streamed = await client.send(req);
  if (streamed.statusCode >= 400) {
    final errBody = await streamed.stream.bytesToString();
    throw HttpSseException(
      statusCode: streamed.statusCode,
      body: errBody,
    );
  }

  await for (final line in streamed.stream
      .transform(utf8.decoder)
      .transform(const LineSplitter())) {
    yield line;
  }
}

class HttpSseException implements Exception {
  const HttpSseException({required this.statusCode, required this.body});
  final int statusCode;
  final String body;
}
