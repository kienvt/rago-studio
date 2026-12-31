import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../app/widgets/luminous_motion.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `01-setup-wizard` — First-Run Setup Wizard
/// Synced 1:1 from Stitch `design/stitch/screens/01-setup-wizard.html`.
class SetupWizardScreen extends ConsumerWidget {
  const SetupWizardScreen({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(studioProvider);
    final ctrl = ref.read(studioProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // Top Header Bar (44px, flat, 1px bottom border)
          Container(
            height: StudioTokens.desktopTopBarHeight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: StudioTokens.glassSurface(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const CivicShieldCrest(size: 22),
                    const SizedBox(width: 8),
                    const Text(
                      'GovAgent Studio',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: StudioTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: StudioTokens.glassSubtle(context),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: StudioTokens.glassBorder(context)),
                      ),
                      child: const Text(
                        'Thiết lập lần đầu',
                        style: TextStyle(
                          fontSize: 11,
                          color: StudioTokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const Row(
                  children: [
                    _StepChip(label: '1. Môi trường & Agent', active: true),
                    Icon(Icons.chevron_right,
                        size: 16, color: StudioTokens.textMuted),
                    _StepChip(label: '2. Mở khóa Kho mã hóa', active: false),
                    Icon(Icons.chevron_right,
                        size: 16, color: StudioTokens.textMuted),
                    _StepChip(
                      label: '3. Chọn Không gian làm việc',
                      active: false,
                    ),
                  ],
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.language, size: 15),
                      label: const Text('Tiếng Việt'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 28),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: ctrl.toggleDarkMode,
                      icon: Icon(
                        s.darkMode ? Icons.dark_mode : Icons.light_mode,
                        size: 18,
                      ),
                      tooltip: 'Chuyển chế độ Sáng/Tối',
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Main Centered Setup Container (max 920px)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: StudioTokens.glassSurface(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StudioTokens.glassBorder(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '1. Chọn chế độ vận hành hạ tầng',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: StudioTokens.textPrimary,
                              ),
                            ),
                            Text(
                              'CHÍNH SÁCH ĐỊNH TUYẾN DỮ LIỆU',
                              style: StudioTheme.mono(
                                size: 11,
                                color: StudioTokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _InfraModeCard(
                                badge: 'Riêng tư cục bộ',
                                badgeBg: StudioTokens.bgContainer,
                                badgeFg: StudioTokens.textPrimary,
                                title: 'Cục bộ 100% (Local)',
                                desc:
                                    'Chạy hoàn toàn trên máy trạm với mô hình nội bộ Ollama/vLLM và SQLite mã hóa.',
                                selected: s.operatingMode == 'local',
                                onTap: () => ctrl.setOperatingMode('local'),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _InfraModeCard(
                                badge: 'Khuyến nghị',
                                badgeBg: StudioTokens.mobiBlueSoft,
                                badgeFg: StudioTokens.mobiBlue,
                                title: 'Lai an toàn (Hybrid)',
                                desc:
                                    'Tự động ẩn danh PII trước khi gọi đám mây; dữ liệu Hạn chế/Mật tự ép định tuyến Nội bộ.',
                                selected: s.operatingMode == 'hybrid',
                                onTap: () => ctrl.setOperatingMode('hybrid'),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _InfraModeCard(
                                badge: 'MẬT • Không Internet',
                                badgeBg: StudioTokens.civicRedSoft,
                                badgeFg: StudioTokens.civicRed,
                                title: 'Cách ly mạng (Air-Gapped)',
                                desc:
                                    'Khóa cứng mọi kết nối ra Internet, chỉ cho phép máy chủ LLM trong dải IP nội bộ.',
                                selected: s.operatingMode == 'air_gapped',
                                onTap: () => ctrl.setOperatingMode('air_gapped'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Section 2: Auto-scan CLI Agents (ACP)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Các Agent dòng lệnh đã phát hiện (ACP)',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: StudioTokens.textPrimary,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: s.isScanning ? null : ctrl.scanAcpAgents,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: Text(
                                s.isScanning
                                    ? 'Đang quét...'
                                    : 'Quét lại hệ thống',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Flowing tricolor progress bar from Stitch 01-setup-wizard.html
                        LuminousProgressBar(
                          value: s.isScanning ? 0.65 : 1.0,
                          height: 3,
                          lowPowerMode: s.lowPowerMode,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: StudioTokens.glassSurface(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: StudioTokens.glassBorder(context)),
                          ),
                          child: Column(
                            children: [
                              for (int i = 0; i < s.acpAgents.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    color: StudioTokens.glassBorder(context),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Checkbox(
                                        value: s.acpAgents[i].enabled,
                                        activeColor: StudioTokens.mobiBlue,
                                        onChanged: (_) {},
                                      ),
                                      SizedBox(
                                        width: 165,
                                        child: Text(
                                          s.acpAgents[i].displayName,
                                          style: StudioTheme.mono(
                                            size: 12,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          s.acpAgents[i].resolvedPath ??
                                              s.acpAgents[i].command,
                                          style: StudioTheme.mono(
                                            size: 11,
                                            color: StudioTokens.textSecondary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: s.acpAgents[i].detected
                                                  ? StudioTokens.mobiBlue
                                                  : StudioTokens.starGold,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            s.acpAgents[i].detected
                                                ? s.acpAgents[i].description
                                                : 'Chưa phát hiện trên PATH',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: StudioTokens.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Zero-Trust Security Commitment Summary Box
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: StudioTokens.glassSubtle(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: StudioTokens.glassBorder(context)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: StudioTokens.mobiBlueSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Icon(
                                  Icons.verified_user,
                                  size: 17,
                                  color: StudioTokens.mobiBlue,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Cơ chế Zero-Trust mặc định: Kho dữ liệu được mã hóa AES-256 (SQLCipher), bộ lọc Kho PII chặn CCCD/MST/SĐT ngay tại lõi Rust trước khi dữ liệu rời máy trạm.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: StudioTokens.textSecondary,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Divider(color: StudioTokens.glassBorder(context)),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            OutlinedButton(
                              onPressed: onContinue,
                              child: const Text('Bỏ qua, dùng cấu hình mặc định'),
                            ),
                            FilledButton.icon(
                              onPressed: onContinue,
                              icon: const Icon(Icons.arrow_forward, size: 16),
                              label: const Text('Tiếp tục tới Không gian làm việc'),
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _StepChip extends StatelessWidget {
  const _StepChip({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? StudioTokens.mobiBlueSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          color: active ? StudioTokens.mobiBlue : StudioTokens.textSecondary,
        ),
      ),
    );
  }
}

class _InfraModeCard extends StatelessWidget {
  const _InfraModeCard({
    required this.badge,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    required this.desc,
    required this.selected,
    required this.onTap,
  });

  final String badge;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String desc;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? StudioTokens.mobiBlueSoft : StudioTokens.bgSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? StudioTokens.mobiBlue : StudioTokens.borderDefault,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: StudioTheme.mono(size: 10.5, color: badgeFg),
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: StudioTokens.mobiBlue,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: StudioTokens.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              desc,
              style: const TextStyle(
                fontSize: 12.5,
                color: StudioTokens.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
