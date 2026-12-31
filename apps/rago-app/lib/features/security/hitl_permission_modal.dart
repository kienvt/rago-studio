import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../core/daemon/studio_api_client.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `13-hitl-permission-modal` — HITL Security Permission Modal (`session/request_permission`)
/// Synced 1:1 from Stitch `design/stitch/screens/13-hitl-permission-modal.html`.
class HitlPermissionModal extends ConsumerStatefulWidget {
  const HitlPermissionModal({
    super.key,
    required this.approval,
    required this.classification,
  });

  final PendingApprovalModel approval;
  final String classification;

  @override
  ConsumerState<HitlPermissionModal> createState() =>
      _HitlPermissionModalState();
}

class _HitlPermissionModalState extends ConsumerState<HitlPermissionModal> {
  final _feedbackCtrl = TextEditingController();

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(String decision) async {
    await ref.read(studioProvider.notifier).decideApproval(
          widget.approval.id,
          decision,
          decidedBy: 'desktop',
          feedback: _feedbackCtrl.text.trim(),
        );
    if (mounted) Navigator.of(context).pop(decision);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final apr = widget.approval;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: CivicHaloCard(
          lowPowerMode: s.lowPowerMode,
          borderRadius: 22,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Modal Header
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: StudioTokens.glassBorder(context)),
                  ),
                ),
                child: Row(
                  children: [
                    const CivicShieldCrest(size: 24),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Agent yêu cầu phê duyệt thao tác (HITL)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: StudioTokens.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: StudioTokens.bgContainer,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        apr.id,
                        style: StudioTheme.mono(size: 11),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Modal Body
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MetaPill(
                          label: 'Agent:',
                          value: apr.agentId,
                          bg: StudioTokens.mobiBlueSoft,
                          fg: StudioTokens.mobiBlue,
                        ),
                        _MetaPill(
                          label: 'Hành động:',
                          value: apr.toolName,
                          bg: StudioTokens.bgContainer,
                          fg: StudioTokens.textPrimary,
                        ),
                        ClassificationBadge(label: widget.classification),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Lệnh hệ thống dự kiến thực thi (đã phân tích cây AST):',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: StudioTokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: StudioTokens.terminalBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: SelectableText(
                        apr.commandPreview ?? apr.summary,
                        style: StudioTheme.mono(
                          size: 12,
                          color: StudioTokens.terminalFg,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.folder_outlined,
                                size: 15, color: StudioTokens.mobiBlue),
                            SizedBox(width: 4),
                            Text(
                              'Workspace Jail: Hợp lệ',
                              style: TextStyle(
                                fontSize: 12,
                                color: StudioTokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.wifi_off,
                                size: 15, color: StudioTokens.textSecondary),
                            SizedBox(width: 4),
                            Text(
                              'Mạng: Đã khóa (Air-Gap Sandbox)',
                              style: TextStyle(
                                fontSize: 12,
                                color: StudioTokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 3. PolicyGate Risk Banner
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: StudioTokens.amberSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: StudioTokens.amberBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: StudioTokens.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              apr.policyNotice,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF832700),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 4. Optional Feedback Input
                    TextField(
                      controller: _feedbackCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText:
                            'Ghi chú hướng dẫn cho Agent nếu từ chối (tùy chọn)...',
                        hintStyle: TextStyle(
                          fontSize: 12.5,
                          color: StudioTokens.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 5. Modal Footer (3 buttons)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: StudioTokens.glassSubtle(context),
                  border: Border(
                    top: BorderSide(color: StudioTokens.glassBorder(context)),
                  ),
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => _submit('deny'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: StudioTokens.civicRed,
                        side: const BorderSide(color: StudioTokens.civicRed),
                      ),
                      child: const Text('Từ chối'),
                    ),
                    OutlinedButton(
                      onPressed: () => _submit('allow_session'),
                      child: const Text('Luôn cho phép trong phiên'),
                    ),
                    FilledButton(
                      onPressed: () => _submit('allow_once'),
                      child: const Text('Cho phép 1 lần'),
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

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
  });

  final String label;
  final String value;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: StudioTokens.textSecondary,
          ),
        ),
        const SizedBox(width: 4),
        Container(
          constraints: const BoxConstraints(maxWidth: 260),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: StudioTheme.mono(size: 11, color: fg),
          ),
        ),
      ],
    );
  }
}
