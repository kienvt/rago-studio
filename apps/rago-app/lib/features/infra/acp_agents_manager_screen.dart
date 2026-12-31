import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/layout/studio_desktop_shell.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `17-acp-agents-manager` — ACP Agents Manager (`agy acp`, `pi-acp`, `claude-agent-acp`)
/// Hosted inside persistent `StudioDesktopShell` with shared `SystemInfraTabBar`.
class AcpAgentsManagerScreen extends ConsumerStatefulWidget {
  const AcpAgentsManagerScreen({
    super.key,
    required this.onNavigate,
  });

  final ValueChanged<StudioRoute> onNavigate;

  @override
  ConsumerState<AcpAgentsManagerScreen> createState() =>
      _AcpAgentsManagerScreenState();
}

class _AcpAgentsManagerScreenState
    extends ConsumerState<AcpAgentsManagerScreen> {
  int _selectedIdx = 0;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final ctrl = ref.read(studioProvider.notifier);
    final agents = s.acpAgents;
    final active = agents.isNotEmpty
        ? agents[_selectedIdx.clamp(0, agents.length - 1)]
        : null;

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          SystemInfraTabBar(
            activeRoute: StudioRoute.acpAgentsManager,
            onNavigate: widget.onNavigate,
          ),

          // Page header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: StudioTokens.glassSubtle(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quản lý Agent ACP cục bộ & từ xa',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Kết nối các tác tử lập trình và nghiệp vụ qua giao thức chuẩn ACP dưới kiểm soát của PolicyGate',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: StudioTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: s.isScanning ? null : ctrl.scanAcpAgents,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: Text(
                        s.isScanning ? 'Đang quét...' : 'Quét lại CLI trên máy',
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        if (active != null) ctrl.testHandshake(active.id);
                      },
                      icon: const Icon(Icons.handshake_outlined, size: 16),
                      label: const Text('Kiểm tra bắt tay'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Master-Detail split layout (340px list + fluid details)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 340,
                    child: ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, left: 4),
                          child: Text(
                            'DANH SÁCH AGENT ĐÃ KHAI BÁO (${agents.length})',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: StudioTokens.textSecondary,
                            ),
                          ),
                        ),
                        for (int i = 0; i < agents.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              onTap: () => setState(() => _selectedIdx = i),
                              child: CivicHaloCard(
                                active: _selectedIdx == i,
                                lowPowerMode: s.lowPowerMode,
                                backgroundColor: _selectedIdx == i
                                    ? StudioTokens.mobiBlueSoft
                                    : StudioTokens.bgSurface,
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              agents[i].displayName,
                                              overflow: TextOverflow.ellipsis,
                                              style: StudioTheme.mono(
                                                size: 13,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: agents[i].onPremVerified
                                                  ? StudioTokens.civicRedSoft
                                                  : StudioTokens.mobiBlueSoft,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              agents[i].onPremVerified
                                                  ? 'Cho phép MẬT'
                                                  : agents[i].detected
                                                      ? 'Sẵn sàng'
                                                      : 'Chưa cài',
                                              style: StudioTheme.mono(
                                                size: 10.5,
                                                color: agents[i].onPremVerified
                                                    ? StudioTokens.civicRed
                                                    : StudioTokens.mobiBlue,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        agents[i].description,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: StudioTokens.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        agents[i].resolvedPath ??
                                            agents[i].command,
                                        overflow: TextOverflow.ellipsis,
                                        style: StudioTheme.mono(
                                          size: 11,
                                          color: StudioTokens.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Detail cards
                  if (active != null)
                    Expanded(
                      child: ListView(
                        children: [
                          _DetailCard(
                            icon: Icons.terminal,
                            title: 'Cấu hình khởi chạy & Đường dẫn',
                            trailing: 'stdio • JSON-RPC 2.0',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _ReadonlyField(
                                  label: 'Đường dẫn tệp thực thi',
                                  value: active.resolvedPath ?? active.command,
                                ),
                                const SizedBox(height: 10),
                                _ReadonlyField(
                                  label: 'Tham số dòng lệnh',
                                  value: active.args.isEmpty
                                      ? '(mặc định stdio)'
                                      : active.args.join(' '),
                                ),
                                const SizedBox(height: 10),
                                _ReadonlyField(
                                  label:
                                      'Biến môi trường được phép (env_clear + allowlist)',
                                  value: active.envAllowlist.isEmpty
                                      ? 'Chỉ biến POSIX tối thiểu (0 bí mật)'
                                      : active.envAllowlist.join(', '),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          const _DetailCard(
                            icon: Icons.grid_view_outlined,
                            title: 'Ma trận Khả năng (Capabilities Matrix)',
                            trailing: '4 quyền dưới kiểm soát PolicyGate',
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _CapTile(
                                  name: 'fs/read_text_file',
                                  badge: 'Workspace Jail',
                                  desc: 'Đọc tệp trong thư mục dự án',
                                  fg: StudioTokens.mobiBlue,
                                  bg: StudioTokens.mobiBlueSoft,
                                ),
                                _CapTile(
                                  name: 'fs/write_text_file',
                                  badge: 'Bắt buộc hỏi HITL',
                                  desc: 'Sinh Unified Diff trước khi ghi',
                                  fg: StudioTokens.amber,
                                  bg: StudioTokens.amberSoft,
                                ),
                                _CapTile(
                                  name: 'terminal/create',
                                  badge: 'Bắt buộc hỏi HITL',
                                  desc: 'Thực thi lệnh trong OS Sandbox',
                                  fg: StudioTokens.amber,
                                  bg: StudioTokens.amberSoft,
                                ),
                                _CapTile(
                                  name: 'mcp/call_tool (kb-mcp)',
                                  badge: 'Che PII tự động',
                                  desc: 'Truy vấn Sổ tay Tri thức cục bộ',
                                  fg: StudioTokens.piiViolet,
                                  bg: StudioTokens.piiVioletSoft,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          CivicHaloCard(
                            lowPowerMode: s.lowPowerMode,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 10,
                                    runSpacing: 8,
                                    children: [
                                      const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.handshake_outlined,
                                            size: 18,
                                            color: StudioTokens.mobiBlue,
                                          ),
                                          SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              'Kiểm tra Bắt tay Giao thức (Test Handshake)',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      FilledButton.icon(
                                        onPressed: () =>
                                            ctrl.testHandshake(active.id),
                                        icon: const Icon(
                                          Icons.play_arrow,
                                          size: 16,
                                        ),
                                        label:
                                            const Text('Kiểm tra bắt tay ngay'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: StudioTokens.glassSubtle(context),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: StudioTokens.glassBorder(context),
                                      ),
                                    ),
                                    child: Text(
                                      s.lastHandshake == null
                                          ? '-> JSON-RPC initialize (protocolVersion: 1)\n'
                                              '<- Sẵn sàng kiểm tra bắt tay thực tế với ${active.displayName} • PolicyGate: Đang bảo vệ'
                                          : s.lastHandshake!.ok
                                              ? '-> JSON-RPC initialize (${s.lastHandshake!.agentId})\n'
                                                  '<- OK ${s.lastHandshake!.latencyMs}ms • agent: ${s.lastHandshake!.agentName ?? active.displayName} ${s.lastHandshake!.agentVersion ?? ""} • PolicyGate: Đang bảo vệ'
                                              : '-> JSON-RPC initialize (${s.lastHandshake!.agentId})\n'
                                                  '<- LỖI (${s.lastHandshake!.latencyMs}ms): ${s.lastHandshake!.error}\n'
                                                  '${s.lastHandshake!.stderrTail.join('\n')}',
                                      style: StudioTheme.mono(size: 11.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StudioTokens.glassSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioTokens.glassBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: StudioTokens.mobiBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  trailing,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: StudioTheme.mono(
                    size: 11,
                    color: StudioTokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ReadonlyField extends StatelessWidget {
  const _ReadonlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: StudioTokens.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: StudioTokens.glassSubtle(context),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: StudioTokens.glassBorder(context)),
          ),
          child: Text(value, style: StudioTheme.mono(size: 12)),
        ),
      ],
    );
  }
}

class _CapTile extends StatelessWidget {
  const _CapTile({
    required this.name,
    required this.badge,
    required this.desc,
    required this.fg,
    required this.bg,
  });

  final String name;
  final String badge;
  final String desc;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: StudioTokens.glassSubtle(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioTokens.glassBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: StudioTheme.mono(size: 11.5, weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(badge, style: StudioTheme.mono(size: 10, color: fg)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 12,
              color: StudioTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
