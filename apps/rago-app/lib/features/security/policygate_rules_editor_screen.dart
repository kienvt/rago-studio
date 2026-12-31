import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../core/daemon/governance_providers.dart';

/// Screen `16-policygate-rules-editor` — Live PolicyGate & DLP Rules Editor (TOML)
/// Synced 1:1 from Stitch `design/stitch/screens/16-policygate-rules-editor.html`.
class PolicyGateRulesEditorScreen extends ConsumerStatefulWidget {
  const PolicyGateRulesEditorScreen({
    super.key,
    required this.onBackToWorkspace,
    required this.onOpenAuditLog,
  });

  final VoidCallback onBackToWorkspace;
  final VoidCallback onOpenAuditLog;

  @override
  ConsumerState<PolicyGateRulesEditorScreen> createState() =>
      _PolicyGateRulesEditorScreenState();
}

class _PolicyGateRulesEditorScreenState
    extends ConsumerState<PolicyGateRulesEditorScreen> {
  final _globCtrl = TextEditingController();
  final _shellCtrl = TextEditingController();
  final _simCtrl = TextEditingController(text: 'rm -rf /var/data');
  String _simKind = 'shell';
  String? _simVerdict;
  String? _appliedBanner;

  @override
  void dispose() {
    _globCtrl.dispose();
    _shellCtrl.dispose();
    _simCtrl.dispose();
    super.dispose();
  }

  void _runSimulation(GovernanceState gov) {
    final target = _simCtrl.text.trim().toLowerCase();
    if (_simKind == 'shell') {
      for (final cmd in gov.shellDenylist) {
        if (target.contains(cmd.toLowerCase())) {
          setState(
            () => _simVerdict =
                'CHẶN (DENY) — Khớp quy tắc AST Denylist: "$cmd"',
          );
          return;
        }
      }
      setState(
        () => _simVerdict =
            'HỎI DUYỆT (ASK) — Mọi lệnh shell hợp lệ đều yêu cầu duyệt HITL.',
      );
      return;
    }
    for (final g in gov.globBlocklist) {
      final token = g
          .replaceAll('**/', '')
          .replaceAll('~/', '')
          .replaceAll('/**', '')
          .replaceAll('*', '')
          .toLowerCase();
      if (token.isNotEmpty && target.contains(token)) {
        setState(
          () => _simVerdict =
              'CHẶN (DENY) — Đường dẫn khớp Glob Blocklist: "$g"',
        );
        return;
      }
    }
    setState(
      () => _simVerdict = _simKind == 'write'
          ? 'HỎI DUYỆT (ASK) — Ghi tệp trong WorkspaceJail yêu cầu đối chiếu Diff & HITL.'
          : 'CHO PHÉP (ALLOW) — Đọc tệp hợp lệ trong WorkspaceJail (kèm lọc PII).',
    );
  }

  @override
  Widget build(BuildContext context) {
    final gov = ref.watch(governanceProvider);
    final govCtrl = ref.read(governanceProvider.notifier);

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          // Contextual Security Sub-header (40px)
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.gavel_outlined,
                  size: 16,
                  color: StudioTokens.civicRed,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Nhật ký & Chính sách  /  Quy tắc PolicyGate & DLP',
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: StudioTokens.civicRedSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Ưu tiên cứng: Deny > Ask > Allow',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: StudioTokens.civicRed,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () {
                    govCtrl.applyPolicyHot();
                    setState(
                      () => _appliedBanner =
                          'Đã lưu & áp dụng nóng policygate.toml vào rago-daemon (đã ghi Nhật ký BLAKE3).',
                    );
                  },
                  icon: const Icon(Icons.bolt, size: 14),
                  label: const Text('Lưu & Áp dụng nóng'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 26),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1260),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_appliedBanner != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: StudioTokens.emeraldSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _appliedBanner!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: StudioTokens.emerald,
                            ),
                          ),
                        ),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // LEFT COLUMN — Structured VN PII, Glob Blocklist, Shell AST Denylist
                          Expanded(
                            flex: 7,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // 1. VN PII Detector Rules
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.glassSurface(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.fingerprint,
                                            size: 18,
                                            color: StudioTokens.piiViolet,
                                          ),
                                          const SizedBox(width: 8),
                                          const Expanded(
                                            child: Text(
                                              'Bộ nhận diện Dữ liệu Cá nhân Việt Nam (Regex/NER)',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${gov.piiRules.where((r) => r.enabled).length} quy tắc bật',
                                            style: StudioTheme.mono(
                                              size: 11.5,
                                              color: StudioTokens.piiViolet,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 18),
                                      for (final r in gov.piiRules)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: Row(
                                            children: [
                                              Switch(
                                                value: r.enabled,
                                                activeThumbColor:
                                                    StudioTokens.mobiBlue,
                                                onChanged: (_) =>
                                                    govCtrl.togglePiiRule(r.id),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      r.name,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    Text(
                                                      r.matcher,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        color: StudioTokens
                                                            .textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: r.action.contains('Chặn')
                                                      ? StudioTokens.civicRedSoft
                                                      : StudioTokens.piiVioletSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                ),
                                                child: Text(
                                                  r.action,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: r.action
                                                            .contains('Chặn')
                                                        ? StudioTokens.civicRed
                                                        : StudioTokens
                                                            .piiViolet,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // 2. Glob Blocklist
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.glassSurface(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.folder_off,
                                            size: 18,
                                            color: StudioTokens.civicRed,
                                          ),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Danh sách Đường dẫn bị cấm truy cập (Glob Blocklist)',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final g in gov.globBlocklist)
                                            Chip(
                                              label: Text(
                                                g,
                                                style:
                                                    StudioTheme.mono(size: 11.5),
                                              ),
                                              onDeleted: () =>
                                                  govCtrl.removeGlobBlock(g),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller: _globCtrl,
                                              decoration: const InputDecoration(
                                                hintText:
                                                    'Thêm mẫu glob (vd: **/*.key)',
                                                isDense: true,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          OutlinedButton(
                                            onPressed: () {
                                              govCtrl
                                                  .addGlobBlock(_globCtrl.text);
                                              _globCtrl.clear();
                                            },
                                            child: const Text('Thêm'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // 3. Shell AST Denylist
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.glassSurface(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.terminal,
                                            size: 18,
                                            color: StudioTokens.civicRed,
                                          ),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Danh sách Lệnh Shell bị cấm cứng (AST Denylist)',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final c in gov.shellDenylist)
                                            Chip(
                                              backgroundColor:
                                                  StudioTokens.civicRedSoft,
                                              label: Text(
                                                c,
                                                style: StudioTheme.mono(
                                                  size: 11.5,
                                                  color: StudioTokens.civicRed,
                                                ),
                                              ),
                                              onDeleted: () =>
                                                  govCtrl.removeShellDeny(c),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller: _shellCtrl,
                                              decoration: const InputDecoration(
                                                hintText:
                                                    'Thêm lệnh shell bị cấm (vd: dd if=)',
                                                isDense: true,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          OutlinedButton(
                                            onPressed: () {
                                              govCtrl.addShellDeny(
                                                _shellCtrl.text,
                                              );
                                              _shellCtrl.clear();
                                            },
                                            child: const Text('Thêm'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),

                          // RIGHT COLUMN — Live Simulator & PolicyGate TOML
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Policy Rule Simulator
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.glassSurface(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const Text(
                                        'Kiểm thử quy tắc trực tiếp (Dry-Run)',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      DropdownButtonFormField<String>(
                                        initialValue: _simKind,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Loại hành động',
                                          isDense: true,
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                            value: 'shell',
                                            child: Text('Lệnh Shell'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'read',
                                            child: Text('Đọc tệp (fs/read)'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'write',
                                            child: Text('Ghi tệp (fs/write)'),
                                          ),
                                        ],
                                        onChanged: (v) => setState(
                                          () => _simKind = v ?? 'shell',
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      TextField(
                                        controller: _simCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'Lệnh hoặc đường dẫn thử nghiệm',
                                          isDense: true,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      FilledButton.icon(
                                        onPressed: () => _runSimulation(gov),
                                        icon: const Icon(
                                          Icons.play_arrow,
                                          size: 16,
                                        ),
                                        label: const Text('Kiểm thử quy tắc'),
                                      ),
                                      if (_simVerdict != null) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: _simVerdict!
                                                    .startsWith('CHẶN')
                                                ? StudioTokens.civicRedSoft
                                                : StudioTokens.mobiBlueSoft,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            _simVerdict!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: _simVerdict!
                                                      .startsWith('CHẶN')
                                                  ? StudioTokens.civicRed
                                                  : StudioTokens.mobiBlue,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Live TOML Output
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.glassSurface(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Cấu hình policygate.toml (tự sinh trực tiếp)',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: StudioTokens.glassSubtle(context),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: StudioTokens.glassBorder(context),
                                          ),
                                        ),
                                        child: SelectableText(
                                          gov.renderPolicyToml(),
                                          style: StudioTheme.mono(size: 11),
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
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
