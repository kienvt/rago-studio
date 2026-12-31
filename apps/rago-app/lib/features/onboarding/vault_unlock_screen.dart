import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/governance_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `02-vault-unlock` — SQLCipher (AES-256-GCM) Vault Unlock & FIDO2 Auth
/// Synced 1:1 from Stitch `design/stitch/screens/02-vault-unlock.html`.
class VaultUnlockScreen extends ConsumerStatefulWidget {
  const VaultUnlockScreen({
    super.key,
    required this.onBackToSetup,
    required this.onUnlocked,
  });

  final VoidCallback onBackToSetup;
  final VoidCallback onUnlocked;

  @override
  ConsumerState<VaultUnlockScreen> createState() => _VaultUnlockScreenState();
}

class _VaultUnlockScreenState extends ConsumerState<VaultUnlockScreen> {
  int _tab = 0; // 0 = Passphrase, 1 = FIDO2 / YubiKey
  final _passCtrl = TextEditingController(text: 'govagent-2026');
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  void _unlock() {
    if (_tab == 0 && _passCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Vui lòng nhập mật khẩu chính hoặc mã PIN.');
      return;
    }
    setState(() => _error = null);
    ref
        .read(governanceProvider.notifier)
        .unlockVault(_tab == 0 ? 'Passphrase/PIN' : 'FIDO2 / YubiKey');
    widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final gov = ref.watch(governanceProvider);
    final govCtrl = ref.read(governanceProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // Top Stepper Bar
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
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 24),
                const Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _StepPill(label: '✓ 1. Môi trường & Agent', done: true),
                        SizedBox(width: 10),
                        _StepPill(
                          label: '2. Mở khóa Kho mã hóa',
                          active: true,
                        ),
                        SizedBox(width: 10),
                        _StepPill(label: '3. Chọn Không gian làm việc'),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: StudioTokens.mobiBlueSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'Chế độ: Lai an toàn (Hybrid)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: StudioTokens.mobiBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LuminousRotatingHaloCard(
                        lowPowerMode: s.lowPowerMode,
                        borderRadius: 12,
                        child: Padding(
                          padding: const EdgeInsets.all(26),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  SovereignBreathingCrest(
                                    size: 42,
                                    lowPowerMode: s.lowPowerMode,
                                  ),
                                  const SizedBox(width: 14),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Mở khóa Kho dữ liệu mã hóa',
                                          style: TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        SizedBox(height: 3),
                                        Text(
                                          'Dữ liệu phiên làm việc, sổ tay tri thức và nhật ký kiểm toán được bảo vệ bởi SQLCipher (AES-256-GCM).',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: StudioTokens.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Vault Path & Status Card
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: StudioTokens.glassSubtle(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: StudioTokens.glassBorder(context),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.folder_open,
                                          size: 16,
                                          color: StudioTokens.mobiBlue,
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Đường dẫn kho: ',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: StudioTokens.textSecondary,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            gov.vault.path,
                                            overflow: TextOverflow.ellipsis,
                                            style: StudioTheme.mono(
                                              size: 12,
                                              weight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(
                                          gov.vault.locked
                                              ? Icons.lock
                                              : Icons.lock_open,
                                          size: 16,
                                          color: gov.vault.locked
                                              ? StudioTokens.civicRed
                                              : StudioTokens.emerald,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Trạng thái: ${gov.vault.locked ? "Đang khóa" : "Sẵn sàng giải mã"} • Lần mở gần nhất: ${gov.vault.lastUnlockedLabel}',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: StudioTokens.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Auth Method Liquid Glass Tabs
                              LiquidGlassSurface(
                                borderRadius: 999,
                                blurSigma: 22,
                                showShadow: false,
                                padding: const EdgeInsets.all(3),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _AuthTabBtn(
                                        label: 'Mật khẩu chính / Mã PIN',
                                        active: _tab == 0,
                                        onTap: () => setState(() => _tab = 0),
                                      ),
                                    ),
                                    Expanded(
                                      child: _AuthTabBtn(
                                        label: 'Khóa cứng FIDO2 / YubiKey',
                                        active: _tab == 1,
                                        onTap: () => setState(() => _tab = 1),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              if (_tab == 0) ...[
                                TextField(
                                  controller: _passCtrl,
                                  obscureText: _obscure,
                                  onSubmitted: (_) => _unlock(),
                                  decoration: InputDecoration(
                                    labelText: 'Mật khẩu giải mã kho',
                                    errorText: _error,
                                    suffixIcon: IconButton(
                                      onPressed: () =>
                                          setState(() => _obscure = !_obscure),
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility
                                            : Icons.visibility_off,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Checkbox(
                                      value: gov.vault.autoLockEnabled,
                                      activeColor: StudioTokens.mobiBlue,
                                      onChanged: (v) =>
                                          govCtrl.toggleAutoLock(v ?? true),
                                    ),
                                    const Expanded(
                                      child: Text(
                                        'Tự động khóa kho sau 15 phút không thao tác',
                                        style: TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.mobiBlueSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: StudioTokens.mobiBlue
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.usb,
                                        size: 28,
                                        color: StudioTokens.mobiBlue,
                                      ),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Chờ kết nối khóa cứng FIDO2 / YubiKey',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: StudioTokens.mobiBlue,
                                              ),
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              'Cắm khóa bảo mật vào cổng USB và chạm vào cảm biến để xác thực.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color:
                                                    StudioTokens.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 18),
                              FilledButton.icon(
                                onPressed: _unlock,
                                icon: Icon(
                                  _tab == 0 ? Icons.lock_open : Icons.key,
                                  size: 18,
                                ),
                                label: Text(
                                  _tab == 0
                                      ? 'Mở khóa & Khởi động lõi bảo mật'
                                      : 'Xác thực bằng Khóa cứng bảo mật (FIDO2 / YubiKey)',
                                ),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Zero-Retention RAM notice
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: StudioTokens.piiVioletSoft,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: StudioTokens.piiViolet
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                                child: const Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.memory,
                                      size: 18,
                                      color: StudioTokens.piiViolet,
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Cam kết Không lưu giữ khóa (Zero-Retention)',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: StudioTokens.piiViolet,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Khóa giải mã và bảng ánh xạ Kho PII chỉ tồn tại tạm thời trên RAM (bảo vệ bằng zeroize) và tự động xóa sạch ngay khi đóng ứng dụng hoặc khóa màn hình.',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: StudioTokens.textSecondary,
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
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          TextButton(
                            onPressed: widget.onBackToSetup,
                            child: const Text('← Quay lại Bước 1'),
                          ),
                          TextButton(
                            onPressed: _unlock,
                            child: const Text(
                              'Khôi phục bằng Mã dự phòng (Recovery Key)',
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

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.label,
    this.done = false,
    this.active = false,
  });

  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? StudioTokens.mobiBlueSoft
        : done
            ? StudioTokens.emeraldSoft
            : StudioTokens.bgSubtle;
    final fg = active
        ? StudioTokens.mobiBlue
        : done
            ? StudioTokens.emerald
            : StudioTokens.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _AuthTabBtn extends StatelessWidget {
  const _AuthTabBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: active ? StudioTokens.bgSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: active ? Border.all(color: StudioTokens.glassBorder(context)) : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? StudioTokens.mobiBlue : StudioTokens.textSecondary,
          ),
        ),
      ),
    );
  }
}
