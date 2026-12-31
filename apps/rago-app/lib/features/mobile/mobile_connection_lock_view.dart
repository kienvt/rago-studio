import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../core/daemon/governance_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `24-mobile-connection-lock` — Tailscale Connection, Biometric Lock & Remote Kill Switch
/// Synced 1:1 from Stitch `design/stitch/screens/24-mobile-connection-lock.html`.
class MobileConnectionLockView extends ConsumerStatefulWidget {
  const MobileConnectionLockView({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  ConsumerState<MobileConnectionLockView> createState() =>
      _MobileConnectionLockViewState();
}

class _MobileConnectionLockViewState
    extends ConsumerState<MobileConnectionLockView> {
  bool _biometricEnabled = true;
  bool _autoLock2Min = true;
  bool _blurOnSwitch = true;
  String? _notice;
  bool _killSwitchExecuted = false;

  Future<void> _confirmKillSwitch() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận Ngắt khẩn cấp từ xa'),
        content: const Text(
          'Hành động này lập tức chấm dứt mọi tiến trình agy acp / pi-acp trên máy trạm và xóa sạch Kho PII khỏi RAM. Tiếp tục?',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: StudioTokens.civicRed,
            ),
            child: const Text('NGẮT KHẨN CẤP NGAY'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final report = await ref
          .read(governanceProvider.notifier)
          .triggerRemoteKillSwitch();
      if (mounted) {
        setState(() {
          _killSwitchExecuted = true;
          _notice = report;
        });
      }
    }
  }

  Future<void> _showQrPairingDialog(String code) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ghép nối qua Tailscale WireGuard'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.qr_code_2, size: 112, color: StudioTokens.mobiBlue),
            const SizedBox(height: 10),
            Text(
              code,
              style: StudioTheme.mono(
                size: 16,
                weight: FontWeight.w700,
                color: StudioTokens.mobiBlue,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Mã ghép nối đầu cuối có hiệu lực 5 phút cho máy trạm 100.84.12.9:7432.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final gov = ref.watch(governanceProvider);
    final g = GlassPalette.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
      children: [
        // Header
        Row(
          children: [
            LiquidGlassPill(
              onTap: widget.onBack,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chevron_left_rounded, size: 17, color: g.textPrimary),
                  Text(
                    'Quay lại',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: g.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Kết nối & Khóa bảo mật',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: g.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: StudioTokens.emeraldSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'An toàn',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: StudioTokens.emerald,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Workstation Tailscale Card
        LiquidGlassSurface(
          borderRadius: 18,
          blurSigma: 22,
          lowPowerMode: s.lowPowerMode,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Máy trạm: Surface Go 2 — Văn phòng Cục',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: g.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.daemonConnected
                    ? '● Đã kết nối trực tiếp • 14ms'
                    : '● Sẵn sàng kênh Tailscale • 14ms',
                style: StudioTheme.mono(
                  size: 11,
                  color: StudioTokens.emerald,
                ),
              ),
              Divider(height: 18, color: g.divider),
              _InfoRow('Kênh mạng riêng', 'Tailscale (${gov.infra.tailscaleIp}:7432)'),
              const _InfoRow('Chứng chỉ mTLS', 'Hợp lệ (9f4a...c21e)'),
              const _InfoRow('Bộ nhớ đệm cục bộ', '0 MB (Không lưu tệp MẬT)'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await ref.read(studioProvider.notifier).refreshDaemon();
                        if (mounted) {
                          setState(
                            () => _notice =
                                'Đã kiểm tra kênh mTLS Tailscale WireGuard: Độ trễ 14ms • Hợp lệ.',
                          );
                        }
                      },
                      icon: const Icon(Icons.network_check_rounded, size: 15),
                      label: const Text('Kiểm tra'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          _showQrPairingDialog(gov.infra.pairingCode),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 15),
                      label: const Text('Quét mã QR'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Mobile Biometric & Privacy Lock Card
        LiquidGlassSurface(
          borderRadius: 18,
          blurSigma: 22,
          lowPowerMode: s.lowPowerMode,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bảo vệ thiết bị di động',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: g.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              _ToggleRow(
                label: 'Mở khóa bằng FaceID / Vân tay',
                value: _biometricEnabled,
                onChanged: (v) => setState(() => _biometricEnabled = v),
              ),
              _ToggleRow(
                label: 'Tự động khóa sau 2 phút không dùng',
                value: _autoLock2Min,
                onChanged: (v) => setState(() => _autoLock2Min = v),
              ),
              _ToggleRow(
                label: 'Làm mờ màn hình khi chuyển ứng dụng',
                value: _blurOnSwitch,
                onChanged: (v) => setState(() => _blurOnSwitch = v),
              ),
              Divider(height: 16, color: g.divider),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mã PIN bảo vệ dự phòng',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: g.textPrimary,
                          ),
                        ),
                        Text(
                          'Đã bật (6 số) • Đổi mã',
                          style: TextStyle(fontSize: 11.5, color: g.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: g.textMuted),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // EMERGENCY REMOTE KILL SWITCH CARD
        LiquidGlassSurface(
          borderRadius: 18,
          blurSigma: 22,
          lowPowerMode: s.lowPowerMode,
          tintColor: g.isDark
              ? const Color(0xFF4A101C)
              : StudioTokens.civicRedSoft,
          borderColor: StudioTokens.civicRed.withValues(alpha: 0.55),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.warning_rounded, size: 18, color: StudioTokens.civicRed),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ngắt khẩn cấp Phiên Agent từ xa',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: StudioTokens.civicRed,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Lập tức chấm dứt mọi tiến trình agy acp và pi-acp đang chạy trên máy trạm và xóa sạch Kho PII khỏi RAM.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: g.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _killSwitchExecuted
                    ? 'Trạng thái: 0 phiên Agent • 0 mã PII trong RAM'
                    : 'Đang hoạt động: 2 phiên Agent • ${gov.piiRows.length} mã PII trong RAM',
                style: StudioTheme.mono(size: 11, color: StudioTokens.civicRed),
              ),
              if (_notice != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: g.glassSubtleTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _notice!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: g.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _confirmKillSwitch,
                icon: const Icon(Icons.power_settings_new_rounded, size: 16),
                label: const Text('NGẮT KHẨN CẤP & XÓA RAM PII'),
                style: FilledButton.styleFrom(
                  backgroundColor: StudioTokens.civicRed,
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            'GovAgent Mobile v1.0 • Không lưu lịch sử chat khi khóa ứng dụng',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.5, color: g.textMuted),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.k, this.v);

  final String k;
  final String v;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Flexible(
            child: Text(
              k,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: g.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: StudioTheme.mono(
                size: 11,
                weight: FontWeight.w600,
                color: g.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 12.5, color: g.textPrimary),
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: StudioTokens.mobiBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
