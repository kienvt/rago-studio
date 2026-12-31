import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/studio_theme.dart';
import '../theme/studio_tokens.dart';
import 'liquid_glass.dart';

class MarkdownHeading {
  const MarkdownHeading({
    required this.level,
    required this.text,
    required this.lineIndex,
  });

  final int level;
  final String text;
  final int lineIndex;
}

/// Extracts `#`, `##`, `###` headings from Markdown content for Outline navigation.
List<MarkdownHeading> extractMarkdownHeadings(String markdown) {
  final headings = <MarkdownHeading>[];
  final lines = markdown.split('\n');
  bool inFence = false;
  for (int i = 0; i < lines.length; i++) {
    final trimmed = lines[i].trimLeft();
    if (trimmed.startsWith('```')) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    final match = RegExp(r'^(#{1,4})\s+(.+)$').firstMatch(trimmed);
    if (match != null) {
      headings.add(
        MarkdownHeading(
          level: match.group(1)!.length,
          text: match.group(2)!.trim().replaceAll(RegExp(r'\s+#+$'), ''),
          lineIndex: i,
        ),
      );
    }
  }
  return headings;
}

/// Native, zero-dependency GitHub Flavored Markdown (GFM) renderer tailored for
/// GovAgent Studio (Apple Liquid Glass + Civic Sovereign typography).
/// Renders headings, tables, fenced code blocks with copy button, blockquotes &
/// alerts, checklists, lists, horizontal rules, and inline bold/italic/code/links.
class MarkdownDocumentView extends StatelessWidget {
  const MarkdownDocumentView({
    super.key,
    required this.markdown,
  });

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    final blocks = _parseBlocks(markdown);

    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final block in blocks) _buildBlock(context, g, block),
        ],
      ),
    );
  }

  Widget _buildBlock(
    BuildContext context,
    GlassPalette g,
    _MdBlock block,
  ) {
    switch (block.kind) {
      case _MdKind.heading:
        final level = block.level;
        final size = switch (level) {
          1 => 22.0,
          2 => 17.5,
          3 => 15.0,
          _ => 13.5,
        };
        return Padding(
          padding: EdgeInsets.only(
            top: level == 1 ? 6 : 16,
            bottom: level <= 2 ? 8 : 5,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                _parseInline(
                  block.text,
                  TextStyle(
                    fontSize: size,
                    fontWeight: FontWeight.w700,
                    height: 1.32,
                    color: g.textPrimary,
                  ),
                  g,
                ),
              ),
              if (level <= 2) ...[
                const SizedBox(height: 6),
                Divider(height: 1, color: g.divider),
              ],
            ],
          ),
        );

      case _MdKind.codeBlock:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: g.isDark
                ? const Color(0xCC0A1220)
                : const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: g.isDark
                  ? const Color(0x33FFFFFF)
                  : const Color(0xFF1E293B),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E293B),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
                ),
                child: Row(
                  children: [
                    Text(
                      block.language.isEmpty ? 'code' : block.language,
                      style: StudioTheme.mono(
                        size: 10.5,
                        weight: FontWeight.w600,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: block.text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Đã sao chép đoạn mã'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.copy_rounded,
                              size: 12,
                              color: Color(0xFFCBD5E1),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Sao chép',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: Color(0xFFCBD5E1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                child: Text(
                  block.text,
                  style: StudioTheme.mono(
                    size: 12,
                    color: const Color(0xFFE2E8F0),
                  ).copyWith(height: 1.55),
                ),
              ),
            ],
          ),
        );

      case _MdKind.table:
        if (block.rows.isEmpty) return const SizedBox.shrink();
        final colCount = block.rows
            .map((r) => r.length)
            .fold<int>(0, (a, b) => a > b ? a : b);
        if (colCount == 0) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: g.glassSubtleTint,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: g.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 34,
              dataRowMaxHeight: 68,
              columnSpacing: 18,
              horizontalMargin: 14,
              headingRowColor: WidgetStatePropertyAll(
                StudioTokens.mobiBlue.withValues(alpha: g.isDark ? 0.22 : 0.08),
              ),
              columns: [
                for (int c = 0; c < colCount; c++)
                  DataColumn(
                    label: Text(
                      c < block.rows.first.length ? block.rows.first[c] : '',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: g.textPrimary,
                      ),
                    ),
                  ),
              ],
              rows: [
                for (int r = 1; r < block.rows.length; r++)
                  DataRow(
                    cells: [
                      for (int c = 0; c < colCount; c++)
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 320),
                            child: Text.rich(
                              _parseInline(
                                c < block.rows[r].length
                                    ? block.rows[r][c]
                                    : '',
                                TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: g.textPrimary,
                                ),
                                g,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );

      case _MdKind.blockquote:
        final accent = _alertAccent(block.alertType);
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: g.isDark ? 0.16 : 0.08),
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(10),
            ),
            border: Border(
              left: BorderSide(color: accent, width: 3.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (block.alertType.isNotEmpty) ...[
                Text(
                  block.alertType,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Text.rich(
                _parseInline(
                  block.text,
                  TextStyle(
                    fontSize: 13,
                    height: 1.55,
                    color: g.textPrimary,
                  ),
                  g,
                ),
              ),
            ],
          ),
        );

      case _MdKind.listItem:
        return Padding(
          padding: EdgeInsets.only(
            left: 8.0 + block.indent * 16.0,
            top: 3,
            bottom: 3,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (block.isChecklist)
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 8),
                  child: Icon(
                    block.checked
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    size: 16,
                    color: block.checked
                        ? StudioTokens.emerald
                        : g.textMuted,
                  ),
                )
              else
                SizedBox(
                  width: 22,
                  child: Text(
                    block.marker,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: g.activeAccentFg,
                    ),
                  ),
                ),
              Expanded(
                child: Text.rich(
                  _parseInline(
                    block.text,
                    TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: g.textPrimary,
                    ),
                    g,
                  ),
                ),
              ),
            ],
          ),
        );

      case _MdKind.hr:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: g.divider),
        );

      case _MdKind.paragraph:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text.rich(
            _parseInline(
              block.text,
              TextStyle(
                fontSize: 13.5,
                height: 1.6,
                color: g.textPrimary,
              ),
              g,
            ),
          ),
        );
    }
  }

  Color _alertAccent(String alert) {
    return switch (alert) {
      'WARNING' => StudioTokens.amber,
      'CAUTION' => StudioTokens.civicRed,
      'IMPORTANT' => StudioTokens.piiViolet,
      'TIP' => StudioTokens.emerald,
      _ => StudioTokens.mobiBlue,
    };
  }

  TextSpan _parseInline(String input, TextStyle base, GlassPalette g) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(
      r'(\[([^\]]+)\]\(([^)]+)\)|`[^`]+`|\*\*[^*]+\*\*|__[^_]+__|~~[^~]+~~|\*[^*]+\*)',
    );
    int pos = 0;
    for (final m in pattern.allMatches(input)) {
      if (m.start > pos) {
        spans.add(TextSpan(text: input.substring(pos, m.start), style: base));
      }
      final token = m.group(0)!;
      if (token.startsWith('[')) {
        var label = m.group(2) ?? token;
        final isCodeLink =
            label.length >= 2 && label.startsWith('`') && label.endsWith('`');
        if (isCodeLink) {
          label = label.substring(1, label.length - 1);
        }
        spans.add(
          TextSpan(
            text: label,
            style: isCodeLink
                ? StudioTheme.mono(
                    size: (base.fontSize ?? 13.5) - 1.0,
                    weight: FontWeight.w600,
                    color: g.activeAccentFg,
                  ).copyWith(
                    decoration: TextDecoration.underline,
                    backgroundColor: g.isDark
                        ? const Color(0x3360A5FA)
                        : StudioTokens.mobiBlueSoft,
                  )
                : base.copyWith(
                    color: g.activeAccentFg,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        final code = token.substring(1, token.length - 1);
        spans.add(
          TextSpan(
            text: ' $code ',
            style: StudioTheme.mono(
              size: (base.fontSize ?? 13.5) - 1.0,
              weight: FontWeight.w500,
              color: g.activeAccentFg,
            ).copyWith(
              backgroundColor: g.isDark
                  ? const Color(0x3360A5FA)
                  : StudioTokens.mobiBlueSoft,
            ),
          ),
        );
      } else if ((token.startsWith('**') && token.endsWith('**')) ||
          (token.startsWith('__') && token.endsWith('__'))) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: base.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('~~') && token.endsWith('~~')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: base.copyWith(decoration: TextDecoration.lineThrough),
          ),
        );
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: base.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      } else {
        spans.add(TextSpan(text: token, style: base));
      }
      pos = m.end;
    }
    if (pos < input.length) {
      spans.add(TextSpan(text: input.substring(pos), style: base));
    }
    return TextSpan(children: spans);
  }
}

/// Crisp line-numbered source code & plain-text viewer.
class LineNumberedCodeView extends StatelessWidget {
  const LineNumberedCodeView({
    super.key,
    required this.content,
  });

  final String content;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    final lines = content.split('\n');
    return Container(
      decoration: BoxDecoration(
        color: g.isDark ? const Color(0xCC0A1220) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: g.divider),
      ),
      child: SelectionArea(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < lines.length; i++)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 42,
                      child: Text(
                        '${i + 1}',
                        textAlign: TextAlign.right,
                        style: StudioTheme.mono(
                          size: 11.5,
                          color: g.textMuted,
                        ).copyWith(height: 1.55),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      lines[i].isEmpty ? ' ' : lines[i],
                      style: StudioTheme.mono(
                        size: 12,
                        color: g.textPrimary,
                      ).copyWith(height: 1.55),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _MdKind {
  heading,
  codeBlock,
  table,
  blockquote,
  listItem,
  hr,
  paragraph,
}

class _MdBlock {
  const _MdBlock({
    required this.kind,
    this.text = '',
    this.level = 1,
    this.language = '',
    this.rows = const [],
    this.alertType = '',
    this.marker = '•',
    this.indent = 0,
    this.isChecklist = false,
    this.checked = false,
  });

  final _MdKind kind;
  final String text;
  final int level;
  final String language;
  final List<List<String>> rows;
  final String alertType;
  final String marker;
  final int indent;
  final bool isChecklist;
  final bool checked;
}

List<_MdBlock> _parseBlocks(String src) {
  final lines = src.replaceAll('\r\n', '\n').split('\n');
  final blocks = <_MdBlock>[];
  int i = 0;

  while (i < lines.length) {
    final raw = lines[i];
    final trimmed = raw.trim();

    if (trimmed.isEmpty) {
      i++;
      continue;
    }

    // Fenced code block
    if (trimmed.startsWith('```')) {
      final lang = trimmed.substring(3).trim();
      final buf = <String>[];
      i++;
      while (i < lines.length && !lines[i].trim().startsWith('```')) {
        buf.add(lines[i]);
        i++;
      }
      if (i < lines.length) i++;
      blocks.add(
        _MdBlock(
          kind: _MdKind.codeBlock,
          language: lang,
          text: buf.join('\n'),
        ),
      );
      continue;
    }

    // Horizontal rule
    if (RegExp(r'^(\-{3,}|\*{3,}|_{3,})$').hasMatch(trimmed)) {
      blocks.add(const _MdBlock(kind: _MdKind.hr));
      i++;
      continue;
    }

    // Heading
    final hMatch = RegExp(r'^(#{1,4})\s+(.+)$').firstMatch(trimmed);
    if (hMatch != null) {
      blocks.add(
        _MdBlock(
          kind: _MdKind.heading,
          level: hMatch.group(1)!.length,
          text: hMatch.group(2)!.trim().replaceAll(RegExp(r'\s+#+$'), ''),
        ),
      );
      i++;
      continue;
    }

    // GFM Table (header row + separator row containing ---)
    if (trimmed.contains('|') &&
        i + 1 < lines.length &&
        RegExp(r'^\|?[\s:\-]+\|[\s:\-\|]+$').hasMatch(lines[i + 1].trim())) {
      final rows = <List<String>>[];
      rows.add(_splitTableRow(trimmed));
      i += 2; // skip separator
      while (i < lines.length &&
          lines[i].trim().contains('|') &&
          lines[i].trim().isNotEmpty) {
        rows.add(_splitTableRow(lines[i].trim()));
        i++;
      }
      blocks.add(_MdBlock(kind: _MdKind.table, rows: rows));
      continue;
    }

    // Blockquote / GitHub Alert
    if (trimmed.startsWith('>')) {
      final qLines = <String>[];
      String alertType = '';
      while (i < lines.length && lines[i].trim().startsWith('>')) {
        var content = lines[i].trim().substring(1).trimLeft();
        final alertMatch =
            RegExp(r'^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]$')
                .firstMatch(content);
        if (alertMatch != null && qLines.isEmpty) {
          alertType = alertMatch.group(1)!;
        } else {
          qLines.add(content);
        }
        i++;
      }
      blocks.add(
        _MdBlock(
          kind: _MdKind.blockquote,
          alertType: alertType,
          text: qLines.join('\n'),
        ),
      );
      continue;
    }

    // Checklist / Bullet / Ordered list
    final checkMatch =
        RegExp(r'^(\s*)[-*+]\s+\[([ xX])\]\s+(.+)$').firstMatch(raw);
    if (checkMatch != null) {
      final indent = (checkMatch.group(1)!.length / 2).floor();
      blocks.add(
        _MdBlock(
          kind: _MdKind.listItem,
          indent: indent,
          isChecklist: true,
          checked: checkMatch.group(2)!.toLowerCase() == 'x',
          text: checkMatch.group(3)!,
        ),
      );
      i++;
      continue;
    }

    final bulletMatch = RegExp(r'^(\s*)[-*+]\s+(.+)$').firstMatch(raw);
    if (bulletMatch != null) {
      final indent = (bulletMatch.group(1)!.length / 2).floor();
      blocks.add(
        _MdBlock(
          kind: _MdKind.listItem,
          indent: indent,
          marker: '•',
          text: bulletMatch.group(2)!,
        ),
      );
      i++;
      continue;
    }

    final ordMatch = RegExp(r'^(\s*)(\d+\.)\s+(.+)$').firstMatch(raw);
    if (ordMatch != null) {
      final indent = (ordMatch.group(1)!.length / 2).floor();
      blocks.add(
        _MdBlock(
          kind: _MdKind.listItem,
          indent: indent,
          marker: ordMatch.group(2)!,
          text: ordMatch.group(3)!,
        ),
      );
      i++;
      continue;
    }

    // Paragraph (join contiguous plain lines)
    final para = <String>[trimmed];
    i++;
    while (i < lines.length) {
      final next = lines[i].trim();
      if (next.isEmpty ||
          next.startsWith('#') ||
          next.startsWith('```') ||
          next.startsWith('>') ||
          RegExp(r'^(\s*)[-*+]\s+').hasMatch(lines[i]) ||
          RegExp(r'^(\s*)\d+\.\s+').hasMatch(lines[i]) ||
          RegExp(r'^(\-{3,}|\*{3,}|_{3,})$').hasMatch(next)) {
        break;
      }
      para.add(next);
      i++;
    }
    blocks.add(_MdBlock(kind: _MdKind.paragraph, text: para.join(' ')));
  }

  return blocks;
}

List<String> _splitTableRow(String line) {
  var cleaned = line.trim();
  if (cleaned.startsWith('|')) cleaned = cleaned.substring(1);
  if (cleaned.endsWith('|')) cleaned = cleaned.substring(0, cleaned.length - 1);
  return cleaned.split('|').map((c) => c.trim()).toList();
}
