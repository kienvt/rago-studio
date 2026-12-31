import 'package:flutter/services.dart';

/// Web/fallback exporter: copies exported CSV/TOML content to clipboard cleanly
/// with zero deprecated `dart:html` APIs.
Future<String> exportTextFile({
  required String fileName,
  required String content,
}) async {
  await Clipboard.setData(ClipboardData(text: content));
  return 'Đã sao chép nội dung $fileName (${content.length} ký tự) vào Clipboard sẵn sàng lưu.';
}
