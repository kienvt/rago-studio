import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/layout/studio_desktop_shell.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../core/daemon/governance_providers.dart';

/// Screen `18-mcp-servers-registry` — MCP Servers Registry & Tool Schema Inspector
/// Hosted inside persistent `StudioDesktopShell` with shared `SystemInfraTabBar`.
class McpServersRegistryScreen extends ConsumerStatefulWidget {
  const McpServersRegistryScreen({
    super.key,
    required this.onNavigate,
  });

  final ValueChanged<StudioRoute> onNavigate;

  @override
  ConsumerState<McpServersRegistryScreen> createState() =>
      _McpServersRegistryScreenState();
}

class _McpServersRegistryScreenState
    extends ConsumerState<McpServersRegistryScreen> {
  String _selectedServerId = 'kb-mcp';
  int _selectedToolIdx = 0;

  Future<void> _showConnectDialog() async {
    final nameCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    final endCtrl = TextEditingController(text: 'https://noi-bo.gov.vn/mcp');
    String cls = 'NỘI BỘ';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Kết nối Máy chủ MCP cơ quan'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên định danh MCP (vd: bao-cao-mcp)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subCtrl,
                  decoration: const InputDecoration(labelText: 'Mô tả ngắn'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: endCtrl,
                  decoration: const InputDecoration(labelText: 'Địa chỉ / Lệnh'),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in const ['NỘI BỘ', 'HẠN CHẾ', 'CÔNG KHAI'])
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
              child: const Text('Kết nối'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      ref.read(governanceProvider.notifier).addMcpServer(
            name: nameCtrl.text.trim(),
            subtitle: subCtrl.text.trim().isEmpty
                ? 'Máy chủ MCP nội bộ mở rộng'
                : subCtrl.text.trim(),
            transport: 'HTTPS/SSE (Mạng nội bộ)',
            endpoint: endCtrl.text.trim(),
            classification: cls,
          );
    }
    nameCtrl.dispose();
    subCtrl.dispose();
    endCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gov = ref.watch(governanceProvider);
    final govCtrl = ref.read(governanceProvider.notifier);

    final builtin = gov.mcpServers.firstWhere((s) => s.builtin);
    final external = gov.mcpServers.where((s) => !s.builtin).toList();
    final activeServer = gov.mcpServers.firstWhere(
      (s) => s.id == _selectedServerId,
      orElse: () => builtin,
    );
    final safeToolIdx = activeServer.tools.isEmpty
        ? 0
        : _selectedToolIdx.clamp(0, activeServer.tools.length - 1);
    final activeTool =
        activeServer.tools.isEmpty ? null : activeServer.tools[safeToolIdx];

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          SystemInfraTabBar(
            activeRoute: StudioRoute.mcpServersRegistry,
            onNavigate: widget.onNavigate,
          ),

          Expanded(
            child: Row(
              children: [
                // LEFT MAIN LIST
                Expanded(
                  flex: 7,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Đăng ký Máy chủ MCP & Trình soi Công cụ',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: govCtrl.refreshMcpTools,
                                icon: const Icon(Icons.refresh, size: 15),
                                label: const Text('Làm mới danh sách công cụ'),
                              ),
                              FilledButton.icon(
                                onPressed: _showConnectDialog,
                                icon: const Icon(Icons.add, size: 15),
                                label: const Text('Kết nối Máy chủ MCP'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Featured Built-in kb-mcp card
                      InkWell(
                        onTap: () => setState(() {
                          _selectedServerId = builtin.id;
                          _selectedToolIdx = 0;
                        }),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: StudioTokens.glassSurface(context),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _selectedServerId == builtin.id
                                  ? StudioTokens.mobiBlue
                                  : StudioTokens.borderDefault,
                              width: _selectedServerId == builtin.id ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: StudioTokens.emeraldSoft,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Text(
                                      'Tích hợp sẵn • Đang chạy',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: StudioTokens.emerald,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    'kb-mcp — Kho Tri thức Cục bộ (NotebookLM-Style)',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 16,
                                runSpacing: 6,
                                children: [
                                  _McpFact(
                                    k: 'Giao thức:',
                                    v: builtin.transport,
                                  ),
                                  const _McpFact(
                                    k: 'CSDL:',
                                    v: 'SQLite FTS5 + sqlite-vec (SQLCipher)',
                                  ),
                                  const _McpFact(k: 'Sổ tay đang mở:', v: '4/6'),
                                  const _McpFact(
                                    k: 'Che PII đầu ra:',
                                    v: 'Bật (Bắt buộc)',
                                    highlight: true,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      Text(
                        'Máy chủ MCP cơ quan / mở rộng (${external.length})',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final srv in external)
                        InkWell(
                          onTap: () => setState(() {
                            _selectedServerId = srv.id;
                            _selectedToolIdx = 0;
                          }),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: StudioTokens.glassSurface(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _selectedServerId == srv.id
                                    ? StudioTokens.mobiBlue
                                    : StudioTokens.borderDefault,
                                width: _selectedServerId == srv.id ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            srv.name,
                                            style: StudioTheme.mono(
                                              size: 13,
                                              weight: FontWeight.w700,
                                            ),
                                          ),
                                          ClassificationBadge(
                                            label: srv.classification,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        srv.subtitle,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: StudioTokens.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${srv.transport} • ● Trực tuyến • ${srv.latencyMs}ms • ${srv.tools.length} công cụ',
                                        style: StudioTheme.mono(
                                          size: 11,
                                          color: StudioTokens.emerald,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  color: StudioTokens.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // RIGHT TOOL SCHEMA INSPECTOR (380px)
                Container(
                  width: 380,
                  decoration: BoxDecoration(
                    color: StudioTokens.glassSurface(context),
                    border: Border(
                      left: BorderSide(color: StudioTokens.glassBorder(context)),
                    ),
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        activeServer.name,
                        style: StudioTheme.mono(
                          size: 14.5,
                          weight: FontWeight.w700,
                          color: StudioTokens.mobiBlue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeServer.endpoint,
                        style: StudioTheme.mono(
                          size: 11,
                          color: StudioTokens.textMuted,
                        ),
                      ),
                      const Divider(height: 22),
                      const Text(
                        'DANH SÁCH CÔNG CỤ (TOOLS)',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: StudioTokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < activeServer.tools.length; i++)
                        InkWell(
                          onTap: () => setState(() => _selectedToolIdx = i),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: i == safeToolIdx
                                  ? StudioTokens.mobiBlueSoft
                                  : StudioTokens.bgCanvas,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: i == safeToolIdx
                                    ? StudioTokens.mobiBlue
                                    : StudioTokens.borderDefault,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activeServer.tools[i].name,
                                  style: StudioTheme.mono(
                                    size: 12,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  activeServer.tools[i].description,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: StudioTokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (activeTool != null) ...[
                        const Divider(height: 22),
                        const Text(
                          'JSON INPUT SCHEMA',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: StudioTokens.textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: StudioTokens.glassSubtle(context),
                            borderRadius: BorderRadius.circular(6),
                            border:
                                Border.all(color: StudioTokens.glassBorder(context)),
                          ),
                          child: SelectableText(
                            activeTool.schemaJson,
                            style: StudioTheme.mono(size: 11),
                          ),
                        ),
                      ],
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
}

class _McpFact extends StatelessWidget {
  const _McpFact({
    required this.k,
    required this.v,
    this.highlight = false,
  });

  final String k;
  final String v;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$k ',
          style: const TextStyle(
            fontSize: 11.5,
            color: StudioTokens.textSecondary,
          ),
        ),
        Text(
          v,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: highlight ? StudioTokens.piiViolet : StudioTokens.textPrimary,
          ),
        ),
      ],
    );
  }
}
