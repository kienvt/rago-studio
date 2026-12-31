import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/governance_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `14-live-session-pii-vault` — Live RAM-Only PII MaskVault Inspector
/// Synced 1:1 from Stitch `design/stitch/screens/14-live-session-pii-vault.html`.
class LiveSessionPiiVaultScreen extends ConsumerStatefulWidget {
  const LiveSessionPiiVaultScreen({
    super.key,
    required this.onBackToWorkspace,
    required this.onOpenAuditLog,
    required this.onOpenPolicyGate,
  });

  final VoidCallback onBackToWorkspace;
  final VoidCallback onOpenAuditLog;
  final VoidCallback onOpenPolicyGate;

  @override
  ConsumerState<LiveSessionPiiVaultScreen> createState() =>
      _LiveSessionPiiVaultScreenState();
}

class _LiveSessionPiiVaultScreenState
    extends ConsumerState<LiveSessionPiiVaultScreen> {
  bool _allRevealed = false;
  String? _statusNotice;

  Future<void> _confirmRevealAll() async {
    if (_allRevealed) {
      ref.read(governanceProvider.notifier).revealAllPii(false);
      setState(() {
        _allRevealed = false;
        _statusNotice = 'Đã ẩn lại toàn bộ giá trị gốc trên giao diện.';
      });
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận mở xem giá trị gốc PII'),
        content: const Text(
          'Hành động giải ẩn danh cục bộ sẽ được ghi vào chuỗi băm kiểm toán BLAKE3 (pii_reveal) theo Luật BVDLCN 91/2025/QH15. Tiếp tục?',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận & Ghi kiểm toán'),
          ),
        ],
      ),
    );
    if (ok == true) {
      ref.read(governanceProvider.notifier).revealAllPii(true);
      setState(() {
        _allRevealed = true;
        _statusNotice =
            'Đã ghi sự kiện pii_reveal vào Nhật ký Kiểm toán BLAKE3.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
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
            child: const Row(
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: StudioTokens.piiViolet,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nhật ký & Chính sách  /  Kho PII trực tiếp — Phiên s_9a42c',
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                ClassificationBadge(label: 'HẠN CHẾ'),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header + Action Buttons
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kho Ẩn danh Dữ liệu Cá nhân (PII Vault — Chỉ lưu trên RAM)',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Kho PII đang lọc trực tiếp trong RAM • 0 byte thô thoát ra ngoài',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: StudioTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _confirmRevealAll,
                                icon: Icon(
                                  _allRevealed
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  size: 16,
                                ),
                                label: Text(
                                  _allRevealed
                                      ? 'Ẩn giá trị gốc'
                                      : 'Hiện giá trị gốc (Yêu cầu xác nhận)',
                                ),
                              ),
                              FilledButton.icon(
                                onPressed: () {
                                  govCtrl.purgePiiRam();
                                  setState(() {
                                    _allRevealed = false;
                                    _statusNotice =
                                        'Đã xóa trắng toàn bộ bảng ánh xạ MaskVault khỏi RAM (zeroize).';
                                  });
                                },
                                icon:
                                    const Icon(Icons.delete_forever, size: 16),
                                label: const Text('Xóa trắng Kho PII khỏi RAM'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: StudioTokens.civicRed,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 3 KPI Cards
                      Row(
                        children: [
                          Expanded(
                            child: _KpiCard(
                              label: 'Thực thể đang che trong phiên',
                              value: '${gov.piiRows.length} mục',
                              accent: StudioTokens.piiViolet,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _KpiCard(
                              label: 'Số lần chặn lộ lên LLM',
                              value: '${gov.piiInterceptCount} lượt',
                              accent: StudioTokens.mobiBlue,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: _KpiCard(
                              label: 'Trạng thái lưu đĩa',
                              value: '0 byte trên ổ cứng',
                              subtitle: 'Tự hủy khi đóng phiên',
                              accent: StudioTokens.emerald,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Compliance Banner (Law 91/2025/QH15 + Zeroizing)
                      PiiBloomWaveContainer(
                        lowPowerMode: s.lowPowerMode,
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: StudioTokens.piiVioletSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: StudioTokens.piiViolet
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.verified_user,
                                size: 18,
                                color: StudioTokens.piiViolet,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Tuân thủ Luật BVDLCN 91/2025/QH15: Toàn bộ giá trị gốc được bọc Zeroizing<String> trên RAM cục bộ, không ghi vào lịch sử hội thoại hay checkpoint.',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_statusNotice != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: StudioTokens.emeraldSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _statusNotice!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: StudioTokens.emerald,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Live PII Vault Mapping Table
                      Container(
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSurface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: StudioTokens.glassBorder(context)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: StudioTokens.glassSubtle(context),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(7),
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'Mã thay thế gửi Agent',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      'Loại định danh VN',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      'Giá trị gốc cục bộ',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'Nguồn phát hiện',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 72,
                                    child: Text(
                                      'Lượt dùng',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 72,
                                    child: Text(
                                      'Thao tác',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                            if (gov.piiRows.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(28),
                                child: Text(
                                  'Kho PII trên RAM đang trống (0 mục). Mọi giá trị trước đó đã được zeroize.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: StudioTokens.textMuted,
                                  ),
                                ),
                              )
                            else
                              for (final row in gov.piiRows) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: PiiTokenPill(
                                            displayText: row.placeholder,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          row.entityType,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12.5),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          row.revealed
                                              ? row.originalValue
                                              : row.maskedValue,
                                          overflow: TextOverflow.ellipsis,
                                          style: StudioTheme.mono(
                                            size: 12,
                                            weight: row.revealed
                                                ? FontWeight.w700
                                                : FontWeight.w400,
                                            color: row.revealed
                                                ? StudioTokens.civicRed
                                                : StudioTokens.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          row.source,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: StudioTokens.textSecondary,
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 72,
                                        child: Text(
                                          '${row.uses} lần',
                                          style: StudioTheme.mono(size: 11.5),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 72,
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: TextButton(
                                            onPressed: () => govCtrl
                                                .revealPiiRow(row.placeholder),
                                            style: TextButton.styleFrom(
                                              minimumSize: const Size(0, 28),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                              ),
                                            ),
                                            child: Text(
                                              row.revealed ? 'Ẩn' : 'Xem',
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                              ],
                          ],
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
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.accent,
    this.subtitle,
  });

  final String label;
  final String value;
  final Color accent;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: StudioTokens.glassSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioTokens.glassBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: StudioTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: const TextStyle(
                fontSize: 11,
                color: StudioTokens.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
