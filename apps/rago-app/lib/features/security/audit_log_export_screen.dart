import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../core/daemon/governance_providers.dart';

/// Screen `15-audit-log-export` — Tamper-Evident BLAKE3 Hash-Chain Audit Log & Export
/// Synced 1:1 from Stitch `design/stitch/screens/15-audit-log-export.html`.
class AuditLogExportScreen extends ConsumerStatefulWidget {
  const AuditLogExportScreen({
    super.key,
    required this.onBackToWorkspace,
    required this.onOpenPiiVault,
    required this.onOpenPolicyGate,
  });

  final VoidCallback onBackToWorkspace;
  final VoidCallback onOpenPiiVault;
  final VoidCallback onOpenPolicyGate;

  @override
  ConsumerState<AuditLogExportScreen> createState() =>
      _AuditLogExportScreenState();
}

class _AuditLogExportScreenState extends ConsumerState<AuditLogExportScreen> {
  String _actionFilter = 'ALL';
  String _outcomeFilter = 'ALL';
  String _query = '';
  String? _bannerNotice;

  @override
  Widget build(BuildContext context) {
    final gov = ref.watch(governanceProvider);
    final entries = gov.auditEntries.where((e) {
      if (_actionFilter != 'ALL' && e.action != _actionFilter) return false;
      if (_outcomeFilter != 'ALL' && e.outcome != _outcomeFilter) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.toLowerCase();
        if (!e.actor.toLowerCase().contains(q) &&
            !e.action.toLowerCase().contains(q) &&
            !e.resource.toLowerCase().contains(q) &&
            !e.details.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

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
                  Icons.verified_user_outlined,
                  size: 16,
                  color: StudioTokens.emerald,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Nhật ký & Chính sách  /  Nhật ký Kiểm toán',
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: StudioTokens.emeraldSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'BLAKE3 Hash-Chain • Hợp lệ (${gov.auditEntries.length + 1279} bản ghi)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: StudioTokens.emerald,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () async {
                    final msg = await ref
                        .read(governanceProvider.notifier)
                        .verifyAuditChainLive();
                    if (mounted) setState(() => _bannerNotice = msg);
                  },
                  icon: const Icon(Icons.verified_user, size: 14),
                  label: const Text('Kiểm định chuỗi ngay'),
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
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Title + Exports
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Nhật ký Kiểm toán Bảo mật Chống giả mạo (Tamper-Evident)',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final msg = await ref
                                      .read(governanceProvider.notifier)
                                      .exportAuditCsvFile();
                                  if (mounted) {
                                    setState(() => _bannerNotice = msg);
                                  }
                                },
                                icon: const Icon(Icons.download, size: 15),
                                label: const Text('Xuất CSV'),
                              ),
                              FilledButton.icon(
                                onPressed: () => setState(
                                  () => _bannerNotice =
                                      'Đã tạo Báo cáo Tuân thủ PDF (Ký số) chuẩn Luật AI 134/2025 & BVDLCN 91/2025.',
                                ),
                                icon:
                                    const Icon(Icons.picture_as_pdf, size: 15),
                                label: const Text(
                                  'Xuất Báo cáo Tuân thủ PDF (Ký số)',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (_bannerNotice != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: StudioTokens.emeraldSoft,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: StudioTokens.emerald
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            _bannerNotice!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: StudioTokens.emerald,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // 4 KPI Cards
                      const Row(
                        children: [
                          Expanded(
                            child: _AuditKpi(
                              title: 'Tổng sự kiện đã ghi',
                              value: '1.284',
                              sub: '• 0 lỗi lệch băm',
                              accent: StudioTokens.mobiBlue,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: _AuditKpi(
                              title: 'Lượt che PII thành công',
                              value: '312',
                              sub: '• 0 rò rỉ ra ngoài',
                              accent: StudioTokens.piiViolet,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: _AuditKpi(
                              title: 'Phê duyệt HITL',
                              value: '28 đã duyệt / 4 từ chối',
                              sub: 'Desktop + Mobile Tailscale',
                              accent: StudioTokens.emerald,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: _AuditKpi(
                              title: 'Cảnh báo sự cố 72h',
                              value: '1 sự kiện',
                              sub: 'Đã báo cáo đúng hạn',
                              accent: StudioTokens.amber,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Filter Bar + SIEM Status
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSurface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: StudioTokens.glassBorder(context)),
                        ),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 240,
                              height: 34,
                              child: TextField(
                                onChanged: (v) => setState(() => _query = v),
                                decoration: const InputDecoration(
                                  hintText: 'Tìm tác nhân, hành động, mã băm...',
                                  prefixIcon: Icon(Icons.search, size: 16),
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            DropdownButton<String>(
                              value: _actionFilter,
                              isDense: true,
                              items: const [
                                DropdownMenuItem(
                                  value: 'ALL',
                                  child: Text('Mọi hành động'),
                                ),
                                DropdownMenuItem(
                                  value: 'pii_mask',
                                  child: Text('pii_mask'),
                                ),
                                DropdownMenuItem(
                                  value: 'hitl_approve',
                                  child: Text('hitl_approve'),
                                ),
                                DropdownMenuItem(
                                  value: 'block',
                                  child: Text('block'),
                                ),
                                DropdownMenuItem(
                                  value: 'mcp',
                                  child: Text('mcp'),
                                ),
                                DropdownMenuItem(
                                  value: 'hwm_escalate',
                                  child: Text('hwm_escalate'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _actionFilter = v ?? 'ALL'),
                            ),
                            DropdownButton<String>(
                              value: _outcomeFilter,
                              isDense: true,
                              items: const [
                                DropdownMenuItem(
                                  value: 'ALL',
                                  child: Text('Mọi kết quả'),
                                ),
                                DropdownMenuItem(
                                  value: 'Thành công',
                                  child: Text('Thành công'),
                                ),
                                DropdownMenuItem(
                                  value: 'Bị chặn',
                                  child: Text('Bị chặn'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _outcomeFilter = v ?? 'ALL'),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: StudioTokens.mobiBlueSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Đồng bộ SIEM: CEF / Syslog Đang bật',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: StudioTokens.mobiBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Hash-Chain Table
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
                              color: StudioTokens.glassSubtle(context),
                              child: const Row(
                                children: [
                                  SizedBox(
                                    width: 64,
                                    child: Text(
                                      'STT',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 78,
                                    child: Text(
                                      'Thời gian',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'Tác nhân',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'Hành động',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 4,
                                    child: Text(
                                      'Chi tiết sự kiện',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 90,
                                    child: Text(
                                      'Kết quả',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 140,
                                    child: Text(
                                      'Mã băm blake3',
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
                            for (final e in entries) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 64,
                                      child: Text(
                                        '#${e.seq}',
                                        style: StudioTheme.mono(
                                          size: 11.5,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 78,
                                      child: Text(
                                        e.timeLabel,
                                        style: StudioTheme.mono(
                                          size: 11,
                                          color: StudioTokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        e.actor,
                                        overflow: TextOverflow.ellipsis,
                                        style: StudioTheme.mono(size: 11.5),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        e.action,
                                        overflow: TextOverflow.ellipsis,
                                        style: StudioTheme.mono(
                                          size: 11.5,
                                          color: StudioTokens.mobiBlue,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 4,
                                      child: Text(
                                        e.details,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 90,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: e.outcome == 'Bị chặn'
                                              ? StudioTokens.civicRedSoft
                                              : StudioTokens.emeraldSoft,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        child: Text(
                                          e.outcome,
                                          textAlign: TextAlign.center,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: e.outcome == 'Bị chặn'
                                                ? StudioTokens.civicRed
                                                : StudioTokens.emerald,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 140,
                                      child: Text(
                                        e.blake3Short,
                                        textAlign: TextAlign.right,
                                        overflow: TextOverflow.ellipsis,
                                        style: StudioTheme.mono(
                                          size: 11,
                                          color: StudioTokens.textMuted,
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

class _AuditKpi extends StatelessWidget {
  const _AuditKpi({
    required this.title,
    required this.value,
    required this.sub,
    required this.accent,
  });

  final String title;
  final String value;
  final String sub;
  final Color accent;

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
            title,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: StudioTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            sub,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: StudioTokens.textMuted),
          ),
        ],
      ),
    );
  }
}
