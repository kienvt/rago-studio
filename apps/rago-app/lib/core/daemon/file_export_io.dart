import 'dart:io';

/// Native Desktop/Mobile exporter: saves UTF-8 file directly to `~/Downloads`
/// (or system temp directory fallback) and returns the absolute path.
Future<String> exportTextFile({
  required String fileName,
  required String content,
}) async {
  final home = Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
  final dir = home != null && Directory('$home/Downloads').existsSync()
      ? Directory('$home/Downloads')
      : Directory.systemTemp;
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(content);
  return 'Đã lưu tệp thực tế tại: ${file.path}';
}
