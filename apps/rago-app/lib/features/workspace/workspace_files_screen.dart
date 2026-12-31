import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../app/widgets/markdown_document_view.dart';
import '../../core/daemon/studio_api_client.dart';
import '../../core/daemon/studio_providers.dart';

/// Workspace File Browser & Markdown / Document / Code / Image Viewer
/// Strictly backed by `rago-daemon` `WorkspaceJail` + `PolicyGate` + `MaskVault`.
class WorkspaceFilesScreen extends ConsumerStatefulWidget {
  const WorkspaceFilesScreen({
    super.key,
    required this.onAttachToChat,
    required this.onOpenOcrQueue,
    required this.onSwitchWorkspace,
  });

  final VoidCallback onAttachToChat;
  final VoidCallback onOpenOcrQueue;
  final VoidCallback onSwitchWorkspace;

  @override
  ConsumerState<WorkspaceFilesScreen> createState() =>
      _WorkspaceFilesScreenState();
}

class _WorkspaceFilesScreenState extends ConsumerState<WorkspaceFilesScreen> {
  String _search = '';
  String _viewMode = 'preview'; // 'preview' | 'raw' | 'masked'
  bool _showOutline = true;

  static const _demoEntries = [
    WorkspaceFileEntry(
      name: 'docs',
      relativePath: 'docs',
      path: './docs',
      isDir: true,
      sizeBytes: 0,
    ),
    WorkspaceFileEntry(
      name: 'README.md',
      relativePath: 'README.md',
      path: './README.md',
      isDir: false,
      sizeBytes: 4280,
      extension: 'md',
    ),
    WorkspaceFileEntry(
      name: 'Cargo.toml',
      relativePath: 'Cargo.toml',
      path: './Cargo.toml',
      isDir: false,
      sizeBytes: 980,
      extension: 'toml',
    ),
  ];

  static const _demoMarkdownDoc = WorkspaceFileDocument(
    name: 'README.md',
    relativePath: 'README.md',
    extension: 'md',
    kind: 'markdown',
    sizeBytes: 4280,
    truncated: false,
    piiCount: 1,
    content: '# RAGO Studio — Trình duyệt Tệp & Tài liệu Markdown\n\n'
        '> [!NOTE]\n'
        '> Chế độ xem thử ngoại tuyến. Khởi chạy `cargo run -p rago-daemon -- --no-auth --bind 127.0.0.1:8787` để duyệt trực tiếp toàn bộ thư mục dự án trên máy bạn.\n\n'
        '## Tính năng được bảo vệ bởi Zero-Trust\n\n'
        '- **WorkspaceJail**: Chỉ đọc tệp nằm bên trong `rootPath` của Workspace đang mở (chặn cứng `../` và symlink escape).\n'
        '- **PolicyGate Glob Blocklist**: Tự động chặn đọc tệp nhạy cảm như `.env`, `*.pem`, `~/.ssh/**`.\n'
        '- **MaskVault 2 chiều**: Chuyển nhanh sang chế độ **Đã che PII** để xem trước nội dung đã ẩn danh CCCD (`001095012345`) trước khi gửi cho Agent.\n'
        '- **Đính kèm nhanh `@file`**: Bấm nút **Đính kèm vào Chat** để hỏi `agy acp` ngay về tệp đang mở.\n\n'
        '## Định dạng hỗ trợ\n\n'
        '| Loại tệp | Chế độ hiển thị | Bảo mật |\n'
        '| --- | --- | --- |\n'
        '| `.md`, `.markdown` | GFM Markdown (Bảng, Code, Checklist, Mục lục) | WorkspaceJail + PII Preview |\n'
        '| `.rs`, `.dart`, `.ts`, `.toml`, `.json` | Trình xem mã nguồn có số dòng | PolicyGate Glob Blocklist |\n'
        '| `.png`, `.jpg`, `.webp` | Xem ảnh trực tiếp | Giới hạn 2 MB cục bộ |\n'
        '| `.pdf` | Thông tin tệp & gửi sang Hàng đợi OCR | Nạp cục bộ vào Sổ tay MCP |\n\n'
        '```bash\n'
        'cargo run -p rago-daemon -- --no-auth --bind 127.0.0.1:8787 --workspace .\n'
        '```\n',
    maskedContent: '# RAGO Studio — Trình duyệt Tệp & Tài liệu Markdown\n\n'
        '- **MaskVault 2 chiều**: Đã ẩn danh CCCD (`<CCCD_1>`) an toàn trước khi gửi cho Agent.\n',
  );

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final s = ref.read(studioProvider);
      if (s.daemonConnected) {
        await ref.read(studioProvider.notifier).refreshWorkspaceFiles();
        final next = ref.read(studioProvider);
        if (next.selectedFileDoc == null) {
          final readme = next.workspaceFiles.where(
            (e) => !e.isDir && e.name.toLowerCase() == 'readme.md',
          );
          if (readme.isNotEmpty) {
            await ref
                .read(studioProvider.notifier)
                .openWorkspaceFile(readme.first.relativePath);
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final ctrl = ref.read(studioProvider.notifier);
    final g = GlassPalette.of(context);

    final entries = s.daemonConnected ? s.workspaceFiles : _demoEntries;
    final filtered = entries.where((e) {
      if (_search.trim().isEmpty) return true;
      return e.name.toLowerCase().contains(_search.trim().toLowerCase());
    }).toList();

    final doc = s.selectedFileDoc ??
        (!s.daemonConnected ? _demoMarkdownDoc : null);
    final isMarkdown = doc?.kind == 'markdown';
    final effectiveMode =
        !isMarkdown && _viewMode == 'preview' ? 'raw' : _viewMode;
    final headings = (doc != null && isMarkdown)
        ? extractMarkdownHeadings(
            effectiveMode == 'masked' ? doc.maskedContent : doc.content,
          )
        : const <MarkdownHeading>[];

    final pathSegments = s.currentBrowsePath
        .split('/')
        .where((p) => p.isNotEmpty)
        .toList();

    return ColoredBox(
      color: Colors.transparent,
      child: Row(
        children: [
          // LEFT PANE: DIRECTORY TREE & BREADCRUMB BROWSER (256px)
          Container(
            width: 256,
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                right: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header with root path & actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.folder_copy_rounded,
                        size: 16,
                        color: g.activeAccentFg,
                      ),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: Text(
                          'Trình duyệt Tệp',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => ctrl.refreshWorkspaceFiles(),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        tooltip: 'Làm mới thư mục',
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: widget.onSwitchWorkspace,
                        icon: const Icon(
                          Icons.drive_file_move_outline,
                          size: 16,
                        ),
                        tooltip: 'Đổi Workspace / Thư mục gốc',
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),

                // Bound root path mono badge
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: g.glassSubtleTint,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: g.divider),
                    ),
                    child: Text(
                      s.workspaceRootPath.isEmpty
                          ? '(Ngoại tuyến — khởi chạy rago-daemon)'
                          : s.workspaceRootPath,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StudioTheme.mono(
                        size: 10.5,
                        color: g.activeAccentFg,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Breadcrumb Navigation Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _BreadcrumbChip(
                          label: 'root',
                          active: pathSegments.isEmpty,
                          onTap: () => ctrl.refreshWorkspaceFiles(path: ''),
                        ),
                        for (int i = 0; i < pathSegments.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Text(
                              '/',
                              style: TextStyle(
                                fontSize: 11,
                                color: g.textMuted,
                              ),
                            ),
                          ),
                          _BreadcrumbChip(
                            label: pathSegments[i],
                            active: i == pathSegments.length - 1,
                            onTap: () {
                              final target =
                                  pathSegments.sublist(0, i + 1).join('/');
                              ctrl.refreshWorkspaceFiles(path: target);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Search Box
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    height: 32,
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      style: TextStyle(fontSize: 12, color: g.textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Lọc tệp/thư mục...',
                        prefixIcon: Icon(Icons.search, size: 15),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 0),
                        hoverColor: Colors.transparent,
                        focusColor: Colors.transparent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Divider(height: 1, color: g.divider),

                // File & Folder List
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(8),
                    children: [
                      if (s.parentBrowsePath != null)
                        _FileListRow(
                          icon: Icons.subdirectory_arrow_left_rounded,
                          iconColor: g.textSecondary,
                          name: '.. (Thư mục cha)',
                          trailing: '',
                          selected: false,
                          isDir: true,
                          onTap: () => ctrl.refreshWorkspaceFiles(
                            path: s.parentBrowsePath!,
                          ),
                        ),
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            'Không có tệp nào phù hợp.',
                            style: TextStyle(
                              fontSize: 12,
                              color: g.textMuted,
                            ),
                          ),
                        )
                      else
                        for (final entry in filtered)
                          _FileListRow(
                            icon: _iconForEntry(entry),
                            iconColor: _colorForEntry(entry, g),
                            name: entry.name,
                            trailing: entry.isDir
                                ? ''
                                : _formatBytes(entry.sizeBytes),
                            selected: !entry.isDir &&
                                doc?.relativePath == entry.relativePath,
                            isDir: entry.isDir,
                            onTap: () {
                              if (entry.isDir) {
                                ctrl.refreshWorkspaceFiles(
                                  path: entry.relativePath,
                                );
                              } else {
                                setState(() => _viewMode = 'preview');
                                ctrl.openWorkspaceFile(entry.relativePath);
                              }
                            },
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // RIGHT PANE: DOCUMENT & MARKDOWN VIEWER
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Viewer Top Toolbar (responsive Wrap — never overflows)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: g.glassSubtleTint,
                    border: Border(bottom: BorderSide(color: g.divider)),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            doc == null
                                ? Icons.description_outlined
                                : _iconForKind(doc.kind),
                            size: 16,
                            color: g.activeAccentFg,
                          ),
                          const SizedBox(width: 7),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 240),
                            child: Text(
                              doc?.relativePath ??
                                  'Chọn tệp bên trái để xem',
                              overflow: TextOverflow.ellipsis,
                              style: StudioTheme.mono(
                                size: 12,
                                weight: FontWeight.w600,
                                color: g.textPrimary,
                              ),
                            ),
                          ),
                          if (doc != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: StudioTokens.mobiBlueSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${doc.kind.toUpperCase()} • ${_formatBytes(doc.sizeBytes)}',
                                style: StudioTheme.mono(
                                  size: 10,
                                  weight: FontWeight.w600,
                                  color: StudioTokens.mobiBlue,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (doc != null)
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (doc.kind == 'markdown' ||
                                doc.kind == 'code' ||
                                doc.kind == 'text')
                              LiquidGlassSurface(
                                borderRadius: 999,
                                blurSigma: 18,
                                lowPowerMode: s.lowPowerMode,
                                showShadow: false,
                                padding: const EdgeInsets.all(2),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isMarkdown)
                                      _ModePillBtn(
                                        label: 'Markdown',
                                        active: effectiveMode == 'preview',
                                        onTap: () => setState(
                                          () => _viewMode = 'preview',
                                        ),
                                      ),
                                    _ModePillBtn(
                                      label: 'Mã gốc',
                                      active: effectiveMode == 'raw',
                                      onTap: () =>
                                          setState(() => _viewMode = 'raw'),
                                    ),
                                    _ModePillBtn(
                                      label: 'Che PII',
                                      active: effectiveMode == 'masked',
                                      violet: true,
                                      onTap: () =>
                                          setState(() => _viewMode = 'masked'),
                                    ),
                                  ],
                                ),
                              ),
                            if (isMarkdown && headings.isNotEmpty)
                              IconButton(
                                onPressed: () => setState(
                                  () => _showOutline = !_showOutline,
                                ),
                                icon: Icon(
                                  Icons.toc_rounded,
                                  size: 17,
                                  color: _showOutline
                                      ? g.activeAccentFg
                                      : g.textMuted,
                                ),
                                tooltip: 'Ẩn/hiện mục lục Markdown',
                                visualDensity: VisualDensity.compact,
                              ),
                            if (doc.content.isNotEmpty)
                              IconButton(
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(
                                      text: effectiveMode == 'masked'
                                          ? doc.maskedContent
                                          : doc.content,
                                    ),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Đã sao chép nội dung tệp'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 15),
                                tooltip: 'Sao chép nội dung',
                                visualDensity: VisualDensity.compact,
                              ),
                            FilledButton.icon(
                              onPressed: () {
                                ctrl.setComposerDraft(
                                  'Đọc và phân tích tệp @${doc.relativePath}: ',
                                );
                                widget.onAttachToChat();
                              },
                              icon: const Icon(Icons.alternate_email, size: 14),
                              label: const Text('Hỏi Agent'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 30),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                textStyle: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

                // Main Viewer Body + Optional Markdown Outline
                Expanded(
                  child: s.isLoadingFile
                      ? const Center(child: CircularProgressIndicator())
                      : s.selectedFileError != null
                          ? _ErrorBanner(message: s.selectedFileError!)
                          : doc == null
                              ? _EmptyFilePlaceholder(
                                  rootPath: s.workspaceRootPath,
                                )
                              : Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: SingleChildScrollView(
                                        padding: const EdgeInsets.all(22),
                                        child: Center(
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 860,
                                            ),
                                            child: _buildDocumentBody(
                                              context,
                                              doc,
                                              effectiveMode,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (isMarkdown &&
                                        _showOutline &&
                                        headings.isNotEmpty)
                                      Container(
                                        width: 210,
                                        decoration: BoxDecoration(
                                          color: StudioTokens.glassSubtle(
                                            context,
                                          ),
                                          border: Border(
                                            left: BorderSide(color: g.divider),
                                          ),
                                        ),
                                        child: ListView(
                                          padding: const EdgeInsets.all(12),
                                          children: [
                                            Text(
                                              'MỤC LỤC MARKDOWN',
                                              style: StudioTheme.mono(
                                                size: 10,
                                                weight: FontWeight.w700,
                                                color: g.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            for (final h in headings)
                                              Padding(
                                                padding: EdgeInsets.only(
                                                  left: (h.level - 1) * 10.0,
                                                  bottom: 6,
                                                ),
                                                child: Text(
                                                  h.text,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: h.level == 1
                                                        ? 12
                                                        : 11.5,
                                                    fontWeight: h.level <= 2
                                                        ? FontWeight.w600
                                                        : FontWeight.w400,
                                                    color: h.level == 1
                                                        ? g.activeAccentFg
                                                        : g.textSecondary,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentBody(
    BuildContext context,
    WorkspaceFileDocument doc,
    String mode,
  ) {
    if (doc.kind == 'image' &&
        doc.imageBase64 != null &&
        doc.imageBase64!.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              base64Decode(doc.imageBase64!),
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${doc.name} • ${_formatBytes(doc.sizeBytes)}',
            style: StudioTheme.mono(
              size: 11,
              color: StudioTokens.textSecondary,
            ),
          ),
        ],
      );
    }

    if (doc.kind == 'pdf' || doc.kind == 'binary') {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: StudioTokens.glassSurface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: StudioTokens.glassBorder(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  doc.kind == 'pdf'
                      ? Icons.picture_as_pdf_rounded
                      : Icons.insert_drive_file_rounded,
                  size: 32,
                  color: doc.kind == 'pdf'
                      ? StudioTokens.civicRed
                      : StudioTokens.mobiBlue,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${doc.relativePath} • ${_formatBytes(doc.sizeBytes)}',
                        style: StudioTheme.mono(
                          size: 11.5,
                          color: StudioTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              doc.kind == 'pdf'
                  ? 'Tài liệu PDF nhị phân. Bạn có thể nạp tài liệu này vào Hàng đợi OCR & Sổ tay Tri thức để trích xuất văn bản tiếng Việt, lập chỉ mục FTS5 và trích dẫn trực tiếp cho Agent.'
                  : 'Tệp nhị phân hoặc kích thước lớn (${_formatBytes(doc.sizeBytes)}) không hỗ trợ hiển thị trực tiếp dạng văn bản.',
              style: const TextStyle(
                fontSize: 13,
                color: StudioTokens.textSecondary,
                height: 1.5,
              ),
            ),
            if (doc.kind == 'pdf') ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: widget.onOpenOcrQueue,
                icon: const Icon(Icons.document_scanner_outlined, size: 16),
                label: const Text('Mở Hàng đợi Nạp & OCR Tài liệu'),
              ),
            ],
          ],
        ),
      );
    }

    final text = mode == 'masked' ? doc.maskedContent : doc.content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (doc.truncated)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: StudioTokens.amberSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: StudioTokens.amber.withValues(alpha: 0.4),
              ),
            ),
            child: const Text(
              'Tệp vượt quá 512 KB — đang hiển thị 512 KB đầu tiên để đảm bảo tốc độ mượt mà.',
              style: TextStyle(fontSize: 12, color: StudioTokens.amber),
            ),
          ),
        if (mode == 'masked')
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: StudioTokens.piiVioletSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: StudioTokens.piiViolet.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              'Đang xem bản đã qua MaskVault cục bộ (${doc.piiCount} thực thể PII mới được phát hiện & che).',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: StudioTokens.piiViolet,
              ),
            ),
          ),
        if (doc.kind == 'markdown' && mode != 'raw')
          MarkdownDocumentView(markdown: text)
        else
          LineNumberedCodeView(content: text),
      ],
    );
  }

  IconData _iconForEntry(WorkspaceFileEntry e) {
    if (e.isDir) return Icons.folder_rounded;
    return switch (e.extension) {
      'md' || 'markdown' || 'mdx' => Icons.article_outlined,
      'pdf' => Icons.picture_as_pdf_outlined,
      'png' || 'jpg' || 'jpeg' || 'webp' || 'gif' => Icons.image_outlined,
      'rs' || 'dart' || 'ts' || 'js' || 'py' || 'go' => Icons.code_rounded,
      'toml' || 'yaml' || 'yml' || 'json' => Icons.data_object_rounded,
      _ => Icons.description_outlined,
    };
  }

  Color _colorForEntry(WorkspaceFileEntry e, GlassPalette g) {
    if (e.isDir) return StudioTokens.mobiBlue;
    return switch (e.extension) {
      'md' || 'markdown' => g.activeAccentFg,
      'pdf' => StudioTokens.civicRed,
      'png' || 'jpg' || 'jpeg' || 'webp' => StudioTokens.emerald,
      'rs' || 'toml' => StudioTokens.amber,
      'dart' => StudioTokens.mobiBlue,
      _ => g.textSecondary,
    };
  }

  IconData _iconForKind(String kind) => switch (kind) {
        'markdown' => Icons.article_rounded,
        'code' => Icons.code_rounded,
        'image' => Icons.image_rounded,
        'pdf' => Icons.picture_as_pdf_rounded,
        _ => Icons.description_outlined,
      };

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }
}

class _BreadcrumbChip extends StatelessWidget {
  const _BreadcrumbChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: active ? StudioTokens.mobiBlueSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: StudioTheme.mono(
            size: 10.5,
            weight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? g.activeAccentFg : g.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _FileListRow extends StatelessWidget {
  const _FileListRow({
    required this.icon,
    required this.iconColor,
    required this.name,
    required this.trailing,
    required this.selected,
    required this.isDir,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String name;
  final String trailing;
  final bool selected;
  final bool isDir;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: selected
              ? StudioTokens.mobiBlue.withValues(alpha: g.isDark ? 0.24 : 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? StudioTokens.mobiBlue.withValues(alpha: 0.4)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: StudioTheme.mono(
                  size: 11.5,
                  weight: isDir || selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? g.activeAccentFg : g.textPrimary,
                ),
              ),
            ),
            if (trailing.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                trailing,
                style: StudioTheme.mono(size: 10, color: g.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModePillBtn extends StatelessWidget {
  const _ModePillBtn({
    required this.label,
    required this.active,
    this.violet = false,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool violet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          gradient: active
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [g.activeLensTop, g.activeLensBottom],
                )
              : null,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? g.rimBorder : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active
                ? (violet ? StudioTokens.piiViolet : g.activeAccentFg)
                : g.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: StudioTokens.civicRedSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: StudioTokens.civicRed.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.gpp_bad_rounded, color: StudioTokens.civicRed),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PolicyGate / WorkspaceJail từ chối truy cập',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: StudioTokens.civicRed,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      message,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: StudioTokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyFilePlaceholder extends StatelessWidget {
  const _EmptyFilePlaceholder({required this.rootPath});

  final String rootPath;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.article_outlined,
            size: 40,
            color: g.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            'Chọn tệp Markdown, mã nguồn hoặc hình ảnh bên trái để xem',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: g.textPrimary,
            ),
          ),
          if (rootPath.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              rootPath,
              style: StudioTheme.mono(size: 11, color: g.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
