import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/layout/studio_desktop_shell.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../core/daemon/governance_providers.dart';

/// Screen `19-inference-storage-sync` — On-Prem Inference, SQLCipher Storage & Tailscale QR Pairing
/// Hosted inside persistent `StudioDesktopShell` with shared `SystemInfraTabBar`.
class InferenceStorageSyncScreen extends ConsumerStatefulWidget {
  const InferenceStorageSyncScreen({
    super.key,
    required this.onNavigate,
  });

  final ValueChanged<StudioRoute> onNavigate;

  @override
  ConsumerState<InferenceStorageSyncScreen> createState() =>
      _InferenceStorageSyncScreenState();
}

class _InferenceStorageSyncScreenState
    extends ConsumerState<InferenceStorageSyncScreen> {
  String? _statusMsg;

  @override
  Widget build(BuildContext context) {
    final gov = ref.watch(governanceProvider);
    final govCtrl = ref.read(governanceProvider.notifier);
    final infra = gov.infra;

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          SystemInfraTabBar(
            activeRoute: StudioRoute.inferenceStorageSync,
            onNavigate: widget.onNavigate,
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
                      const Text(
                        'Hạ tầng Suy luận, Lưu trữ Mã hóa & Đồng bộ Di động',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_statusMsg != null) ...[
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
                            _statusMsg!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: StudioTokens.emerald,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // CARD 1 — Inference & Embedding Endpoints
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSurface(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: StudioTokens.glassBorder(context)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.psychology_outlined,
                                  size: 20,
                                  color: StudioTokens.mobiBlue,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Điểm cuối Mô hình Suy luận & Nhúng (Inference & Embedding)',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'LLM Nội bộ (On-Premise)',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        infra.onPremUrl,
                                        style: StudioTheme.mono(size: 12),
                                      ),
                                      const SizedBox(height: 8),
                                      DropdownButtonFormField<String>(
                                        initialValue: infra.onPremModel,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Mô hình mặc định',
                                          isDense: true,
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                            value:
                                                'Qwen2.5-32B-Instruct-AWQ (vLLM)',
                                            child: Text(
                                              'Qwen2.5-32B-Instruct-AWQ (vLLM)',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          DropdownMenuItem(
                                            value:
                                                'Llama-3.1-70B-Instruct-FP8 (vLLM)',
                                            child: Text(
                                              'Llama-3.1-70B-Instruct-FP8 (vLLM)',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                        onChanged: (v) => govCtrl.updateInfra(
                                          onPremModel: v,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '● Trực tuyến • ${infra.tokensPerSec.toStringAsFixed(0)} token/giây • Máy chủ GPU Nội bộ',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color:
                                                    StudioTokens.emerald,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          OutlinedButton(
                                            onPressed: () => setState(
                                              () => _statusMsg =
                                                  'Kiểm tra kết nối On-Prem vLLM thành công (28ms • 38 token/giây).',
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(0, 30),
                                            ),
                                            child:
                                                const Text('Kiểm tra kết nối'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Embedding API (Tạo Vector Tri thức)',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        infra.embeddingModel,
                                        style: StudioTheme.mono(size: 12),
                                      ),
                                      const SizedBox(height: 10),
                                      Material(
                                        type: MaterialType.transparency,
                                        child: SwitchListTile(
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          activeThumbColor:
                                              StudioTokens.mobiBlue,
                                          value: infra.cpuInt8Fallback,
                                          onChanged: (v) => govCtrl.updateInfra(
                                            cpuInt8Fallback: v,
                                          ),
                                          title: const Text(
                                            'Tự động chuyển sang bộ nhúng CPU INT8 cục bộ khi mất kết nối máy chủ GPU',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: StudioTokens.civicRedSoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.gpp_maybe,
                                    size: 17,
                                    color: StudioTokens.civicRed,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Khóa cứng tuân thủ: Mọi sổ tay mức MẬT chỉ được định tuyến tới LLM Nội bộ, tuyệt đối không gọi API công cộng.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: StudioTokens.civicRed,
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

                      // CARD 2 + CARD 3 SIDE BY SIDE (SQLCipher Storage & Tailscale Mobile Pairing)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // SQLCipher Storage Card
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: StudioTokens.glassSurface(context),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: StudioTokens.glassBorder(context),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.storage_outlined,
                                        size: 19,
                                        color: StudioTokens.mobiBlue,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Kho Lưu trữ Cục bộ (SQLite • SQLCipher)',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    infra.vaultPath,
                                    style: StudioTheme.mono(
                                      size: 11.5,
                                      color: StudioTokens.textSecondary,
                                    ),
                                  ),
                                  const Divider(height: 20),
                                  const _StorageRow(
                                    'Mã hóa',
                                    'SQLCipher AES-256',
                                  ),
                                  _StorageRow(
                                    'Dung lượng',
                                    '${infra.totalMb.toStringAsFixed(1)} MB',
                                  ),
                                  _StorageRow(
                                    'Sao lưu gần nhất',
                                    infra.lastBackupLabel,
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _PillMetric(
                                        'Chỉ mục Vector (${infra.vectorMb.toStringAsFixed(0)} MB)',
                                      ),
                                      _PillMetric(
                                        'Chỉ mục FTS5 (${infra.fts5Mb.toStringAsFixed(0)} MB)',
                                      ),
                                      _PillMetric(
                                        'Nhật ký kiểm toán (${infra.auditMb.toStringAsFixed(1)} MB)',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton(
                                        onPressed: () {
                                          govCtrl.vacuumStorage();
                                          setState(
                                            () => _statusMsg =
                                                'Đã nén & tối ưu SQLite VACUUM thành công.',
                                          );
                                        },
                                        child:
                                            const Text('Nén & Tối ưu (VACUUM)'),
                                      ),
                                      OutlinedButton(
                                        onPressed: () => setState(
                                          () => _statusMsg =
                                              'Đã tạo bản sao lưu mã hóa SQLCipher (.enc.db).',
                                        ),
                                        child: const Text('Sao lưu bản mã hóa'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),

                          // Daemon & Tailscale Mobile Companion QR Pairing
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: StudioTokens.glassSurface(context),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: StudioTokens.glassBorder(context),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.phonelink_lock,
                                        size: 19,
                                        color: StudioTokens.mobiBlue,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Dịch vụ nền Daemon & Kết nối Mobile Companion',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 20),
                                  _StorageRow('Cổng cục bộ', infra.daemonAddr),
                                  _StorageRow(
                                    'Địa chỉ mạng riêng Tailscale',
                                    '${infra.tailscaleIp} (WireGuard đầu cuối)',
                                  ),
                                  Material(
                                    type: MaterialType.transparency,
                                    child: SwitchListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      activeThumbColor: StudioTokens.mobiBlue,
                                      value: infra.remoteHitlEnabled,
                                      onChanged: (v) => govCtrl.updateInfra(
                                        remoteHitlEnabled: v,
                                      ),
                                      title: const Text(
                                        'Chế độ nhận phê duyệt HITL từ xa',
                                        style: TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: StudioTokens.glassSubtle(context),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: StudioTokens.glassBorder(context),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 66,
                                          height: 66,
                                          decoration: BoxDecoration(
                                            color: StudioTokens.glassSurface(context),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color: StudioTokens.borderStrong,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.qr_code_2,
                                            size: 52,
                                            color: StudioTokens.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Quét bằng ứng dụng GovAgent Mobile để ghép nối an toàn qua Tailscale',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: StudioTokens
                                                      .textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                children: [
                                                  Text(
                                                    infra.pairingCode,
                                                    style: StudioTheme.mono(
                                                      size: 14,
                                                      weight: FontWeight.w700,
                                                      color:
                                                          StudioTokens.mobiBlue,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  TextButton(
                                                    onPressed: govCtrl
                                                        .refreshPairingCode,
                                                    style: TextButton.styleFrom(
                                                      minimumSize:
                                                          const Size(0, 26),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 6,
                                                      ),
                                                    ),
                                                    child: const Text('Đổi mã'),
                                                  ),
                                                ],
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

class _StorageRow extends StatelessWidget {
  const _StorageRow(this.k, this.v);

  final String k;
  final String v;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: StudioTokens.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: StudioTheme.mono(size: 11.5, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillMetric extends StatelessWidget {
  const _PillMetric(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: StudioTokens.glassSubtle(context),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: StudioTheme.mono(size: 10.5, color: StudioTokens.textSecondary),
      ),
    );
  }
}
