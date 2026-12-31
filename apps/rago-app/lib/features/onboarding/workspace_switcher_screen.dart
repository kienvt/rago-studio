import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../core/daemon/governance_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `03-workspace-switcher` — Isolated Workspaces & Classification Gate
/// Synced 1:1 from Stitch `design/stitch/screens/03-workspace-switcher.html`.
class WorkspaceSwitcherScreen extends ConsumerStatefulWidget {
  const WorkspaceSwitcherScreen({
    super.key,
    required this.onOpenWorkspace,
    required this.onLockVault,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenWorkspace;
  final VoidCallback onLockVault;
  final VoidCallback onOpenSettings;

  @override
  ConsumerState<WorkspaceSwitcherScreen> createState() =>
      _WorkspaceSwitcherScreenState();
}

class _WorkspaceSwitcherScreenState
    extends ConsumerState<WorkspaceSwitcherScreen> {
  String _filter = 'ALL';
  String _search = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(governanceProvider.notifier).syncWorkspacesFromDaemon(),
    );
  }

  Future<void> _showRebindFolderDialog(WorkspaceCardItem ws) async {
    final pathCtrl = TextEditingController(text: ws.rootPath);
    bool createIfMissing = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Gắn thư mục cục bộ — ${ws.name}'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thư mục này sẽ trở thành cwd, WorkspaceJail và phạm vi tìm kiếm kb-mcp cho mọi ACP Agent (agy acp, pi-acp, claude-agent-acp) khi bạn mở Không gian này.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: StudioTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pathCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Đường dẫn thư mục trên máy (Root Path)',
                    hintText: '/Users/.../Workspace/du-an-cua-ban',
                    prefixIcon: Icon(Icons.folder_open_outlined, size: 18),
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    value: createIfMissing,
                    onChanged: (v) =>
                        setLocal(() => createIfMissing = v ?? false),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Tự động tạo thư mục nếu chưa tồn tại trên đĩa',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Gắn thư mục'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && pathCtrl.text.trim().isNotEmpty) {
      final err = await ref.read(governanceProvider.notifier).updateWorkspaceRoot(
            id: ws.id,
            rootPath: pathCtrl.text.trim(),
            createDirIfMissing: createIfMissing,
          );
      if (!mounted) return;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: StudioTokens.civicRed,
          ),
        );
      } else {
        final gov = ref.read(governanceProvider);
        if (gov.activeWorkspaceId == ws.id) {
          ref.read(studioProvider.notifier).setWorkspace(
                name: ws.name,
                classification: ws.classification,
                rootPath: pathCtrl.text.trim(),
              );
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã gắn thư mục ${pathCtrl.text.trim()}'),
          ),
        );
      }
    }
    pathCtrl.dispose();
  }

  Future<void> _showCreateWorkspaceDialog() async {
    final nameCtrl = TextEditingController();
    final agencyCtrl =
        TextEditingController(text: 'Cục Chuyển đổi số Quốc gia');
    final rootCtrl = TextEditingController(
      text: ref.read(studioProvider).workspaceRootPath,
    );
    bool createIfMissing = false;
    String cls = 'NỘI BỘ';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Tạo Không gian làm việc cô lập mới'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên Không gian làm việc',
                    hintText: 'Ví dụ: Đề án 06 — Phân hệ Dữ liệu Dân cư',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: agencyCtrl,
                  decoration: const InputDecoration(labelText: 'Đơn vị chủ quản'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rootCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Thư mục dự án trên máy (Root Path)',
                    hintText: '/Users/.../Workspace/du-an-cua-ban',
                    helperText:
                        'ACP agent (agy, pi, claude) & WorkspaceJail sẽ chạy trong thư mục này',
                    prefixIcon: Icon(Icons.folder_outlined, size: 18),
                  ),
                ),
                const SizedBox(height: 6),
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    value: createIfMissing,
                    onChanged: (v) =>
                        setLocal(() => createIfMissing = v ?? false),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Tự động tạo thư mục nếu chưa tồn tại',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Mức độ mật tối đa:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in const [
                      'CÔNG KHAI',
                      'NỘI BỘ',
                      'HẠN CHẾ',
                      'MẬT',
                    ])
                      ChoiceChip(
                        label: Text(c),
                        selected: cls == c,
                        onSelected: (_) => setLocal(() => cls = c),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Tạo Không gian'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final err = await ref.read(governanceProvider.notifier).createWorkspace(
            name: nameCtrl.text.trim(),
            agency: agencyCtrl.text.trim(),
            classification: cls,
            rootPath: rootCtrl.text.trim(),
            createDirIfMissing: createIfMissing,
          );
      if (mounted && err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: StudioTokens.civicRed,
          ),
        );
      }
    }
    nameCtrl.dispose();
    agencyCtrl.dispose();
    rootCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gov = ref.watch(governanceProvider);
    final govCtrl = ref.read(governanceProvider.notifier);
    final studioCtrl = ref.read(studioProvider.notifier);

    final filtered = gov.workspaces.where((w) {
      if (_filter != 'ALL' && !w.classification.contains(_filter)) return false;
      if (_search.trim().isNotEmpty &&
          !w.name.toLowerCase().contains(_search.toLowerCase()) &&
          !w.agency.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // Top Bar
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Row(
              children: [
                const CivicShieldCrest(size: 24),
                const SizedBox(width: 10),
                const Text(
                  'GovAgent Studio',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: StudioTokens.emeraldSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Kho đã mở khóa (SQLCipher)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: StudioTokens.emerald,
                    ),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 170,
                  height: 32,
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'Tìm không gian...',
                      prefixIcon: Icon(Icons.search, size: 16),
                      contentPadding: EdgeInsets.symmetric(vertical: 0),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Flexible(
                  child: Text(
                    'Trần Minh Quân',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: StudioTokens.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    govCtrl.lockVaultNow();
                    widget.onLockVault();
                  },
                  icon: const Icon(Icons.lock, size: 14),
                  label: const Text('Khóa kho ngay'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: StudioTokens.civicRed,
                    minimumSize: const Size(0, 32),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: widget.onOpenSettings,
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  tooltip: 'Cài đặt hệ thống',
                ),
              ],
            ),
          ),

          // Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Chọn Không gian làm việc',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Mỗi không gian gắn với một thư mục dự án thực tế trên máy (cwd & WorkspaceJail cho agy acp / ACP agents), Sổ tay kb-mcp, chính sách PolicyGate và khóa Air-Gap theo mức độ mật.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: StudioTokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: _showCreateWorkspaceDialog,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Tạo Không gian mới'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Filter Pills
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final item in [
                            ('ALL', 'Tất cả (${gov.workspaces.length})'),
                            ('CÔNG KHAI', 'CÔNG KHAI'),
                            ('NỘI BỘ', 'NỘI BỘ'),
                            ('HẠN CHẾ', 'HẠN CHẾ'),
                            ('MẬT', 'MẬT (Air-Gap)'),
                          ])
                            ChoiceChip(
                              label: Text(item.$2),
                              selected: _filter == item.$1,
                              onSelected: (_) =>
                                  setState(() => _filter = item.$1),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // 2-Column Workspace Cards Grid
                      LayoutBuilder(
                        builder: (context, c) {
                          final cols = c.maxWidth >= 780 ? 2 : 1;
                          return Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: [
                              for (final ws in filtered)
                                SizedBox(
                                  width: cols == 2
                                      ? (c.maxWidth - 16) / 2
                                      : c.maxWidth,
                                  child: _WorkspaceCard(
                                    ws: ws,
                                    active: ws.id == gov.activeWorkspaceId,
                                    onRebindFolder: () =>
                                        _showRebindFolderDialog(ws),
                                    onOpen: () async {
                                      await govCtrl.activateWorkspace(ws.id);
                                      studioCtrl.setWorkspace(
                                        name: ws.name,
                                        classification: ws.classification,
                                        rootPath: ws.rootPath,
                                      );
                                      widget.onOpenWorkspace();
                                    },
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Bottom Status Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                top: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Text(
              'Kho cục bộ: 142 MB • SQLite + SQLCipher + FTS5+Vec • Chính sách kiểm toán: Chuỗi băm blake3 đang bật • 2 phiên chờ duyệt HITL',
              overflow: TextOverflow.ellipsis,
              style: StudioTheme.mono(
                size: 11,
                color: StudioTokens.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard({
    required this.ws,
    required this.active,
    required this.onOpen,
    required this.onRebindFolder,
  });

  final WorkspaceCardItem ws;
  final bool active;
  final VoidCallback onOpen;
  final VoidCallback onRebindFolder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StudioTokens.glassSurface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ws.airGapLocked
              ? StudioTokens.civicRed.withValues(alpha: 0.45)
              : active
                  ? StudioTokens.mobiBlue
                  : StudioTokens.borderDefault,
          width: active ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ws.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ClassificationBadge(label: ws.classification),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            ws.agency,
            style: const TextStyle(
              fontSize: 12.5,
              color: StudioTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: StudioTokens.bgSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: StudioTokens.borderDefault),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.folder_outlined,
                  size: 14,
                  color: StudioTokens.mobiBlue,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    ws.rootPath.isEmpty ? '(Chưa gắn thư mục)' : ws.rootPath,
                    overflow: TextOverflow.ellipsis,
                    style: StudioTheme.mono(
                      size: 11,
                      color: StudioTokens.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: onRebindFolder,
                  borderRadius: BorderRadius.circular(6),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      'Đổi thư mục',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: StudioTokens.mobiBlue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MetaChip(label: ws.agentsLabel),
              _MetaChip(label: ws.notebooksLabel),
              _MetaChip(
                label: ws.routingLabel,
                danger: ws.airGapLocked,
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  ws.updatedLabel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: StudioTokens.textMuted,
                  ),
                ),
              ),
              FilledButton(
                onPressed: onOpen,
                style: FilledButton.styleFrom(
                  backgroundColor: ws.airGapLocked
                      ? StudioTokens.civicRed
                      : StudioTokens.mobiBlue,
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Mở Không gian →'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, this.danger = false});

  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: danger ? StudioTokens.civicRedSoft : StudioTokens.bgSubtle,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: danger ? FontWeight.w600 : FontWeight.w500,
          color: danger ? StudioTokens.civicRed : StudioTokens.textSecondary,
        ),
      ),
    );
  }
}
