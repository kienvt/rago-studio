import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `06-diff-file-review` — Full Diff & File Review (`fs/write_text_file`)
/// Synced 1:1 from Stitch `design/stitch/screens/06-diff-file-review.html`.
class DiffFileReviewScreen extends ConsumerStatefulWidget {
  const DiffFileReviewScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<DiffFileReviewScreen> createState() =>
      _DiffFileReviewScreenState();
}

class _DiffFileReviewScreenState extends ConsumerState<DiffFileReviewScreen> {
  bool _splitView = true;
  int _selectedFile = 0;

  static const _files = [
    ('crates/rago-security/src/policy.rs', 12, 2, 'Trong Workspace', true),
    ('configs/policy.gov-vn.toml', 5, 1, 'Cần duyệt HITL', false),
    ('crates/rago-agent/src/runtime.rs', 1, 1, 'Trong Workspace', true),
  ];

  static const _oldLines = [
    (38, ' ', 'pub fn evaluate_route('),
    (39, ' ', '    classification: DataClassification,'),
    (40, ' ', '    target_provider: &ProviderKind,'),
    (41, ' ', ') -> Result<RouteDecision, PolicyError> {'),
    (42, ' ', '    match classification {'),
    (43, ' ', '        DataClassification::Level1Public => Ok(RouteDecision::Allow),'),
    (44, ' ', '        DataClassification::Level2Internal => {'),
    (45, '-', '            Ok(RouteDecision::AllowWithAudit)'),
    (46, '-', '        }'),
    (47, ' ', '        _ => Err(PolicyError::ClassificationRequired),'),
    (48, ' ', '    }'),
    (49, ' ', '}'),
  ];

  static const _newLines = [
    (38, ' ', 'pub fn evaluate_route('),
    (39, ' ', '    classification: DataClassification,'),
    (40, ' ', '    target_provider: &ProviderKind,'),
    (41, ' ', ') -> Result<RouteDecision, PolicyError> {'),
    (42, ' ', '    match classification {'),
    (43, ' ', '        DataClassification::Level1Public => Ok(RouteDecision::Allow),'),
    (44, ' ', '        DataClassification::Level2Internal => {'),
    (45, '+', '            Ok(RouteDecision::AllowWithAudit)'),
    (46, '+', '        }'),
    (47, '+', '        DataClassification::Level3Confidential => {'),
    (48, '+', '            if !target_provider.is_on_prem() {'),
    (49, '+', '                return Err(PolicyError::OnPremRequired);'),
    (50, '+', '            }'),
    (51, '+', '            Ok(RouteDecision::RequireOnPrem)'),
    (52, '+', '        }'),
    (53, ' ', '        _ => Err(PolicyError::ClassificationRequired),'),
    (54, ' ', '    }'),
    (55, ' ', '}'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final ctrl = ref.read(studioProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // Action Header (48px)
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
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
                    OutlinedButton.icon(
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back, size: 15),
                      label: const Text('Quay lại hội thoại'),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Đối chiếu thay đổi đề xuất (',
                      style:
                          TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'fs/write_text_file',
                      style: StudioTheme.mono(
                        size: 12,
                        color: StudioTokens.mobiBlue,
                      ),
                    ),
                    const Text(
                      ')',
                      style:
                          TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: StudioTokens.emeraldSoft,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '+18 dòng thêm',
                        style: StudioTheme.mono(
                          size: 11,
                          color: StudioTokens.emerald,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: StudioTokens.crimsonSoft,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '-4 dòng xóa',
                        style: StudioTheme.mono(
                          size: 11,
                          color: StudioTokens.crimson,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: true, label: Text('Song song')),
                        ButtonSegment(value: false, label: Text('Gộp 1 cột')),
                      ],
                      selected: {_splitView},
                      onSelectionChanged: (v) =>
                          setState(() => _splitView = v.first),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () {
                        if (s.pendingApprovals.isNotEmpty) {
                          ctrl.decideApproval(s.pendingApprovals.last.id, 'deny');
                        }
                        widget.onBack();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: StudioTokens.civicRed,
                        backgroundColor: StudioTokens.civicRedSoft,
                        side: const BorderSide(color: StudioTokens.civicRed),
                      ),
                      child: const Text('Từ chối thay đổi'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () {
                        if (s.pendingApprovals.isNotEmpty) {
                          ctrl.decideApproval(
                            s.pendingApprovals.last.id,
                            'allow_once',
                          );
                        }
                        widget.onBack();
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Chấp nhận & Ghi vào đĩa'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Main 2-column body
          Expanded(
            child: Row(
              children: [
                // Left file list (250px) + Security checks
                Container(
                  width: 250,
                  decoration: BoxDecoration(
                    color: StudioTokens.glassSurface(context),
                    border: Border(
                      right: BorderSide(color: StudioTokens.glassBorder(context)),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(12),
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: Text(
                                'TỆP CHỜ PHÊ DUYỆT (3)',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: StudioTokens.textSecondary,
                                ),
                              ),
                            ),
                            for (int i = 0; i < _files.length; i++)
                              InkWell(
                                onTap: () => setState(() => _selectedFile = i),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  margin: const EdgeInsets.only(bottom: 6),
                                  decoration: BoxDecoration(
                                    color: _selectedFile == i
                                        ? StudioTokens.mobiBlueSoft
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _selectedFile == i
                                          ? StudioTokens.borderDefault
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _files[i].$1,
                                        overflow: TextOverflow.ellipsis,
                                        style: StudioTheme.mono(
                                          size: 11,
                                          weight: FontWeight.w600,
                                          color: _selectedFile == i
                                              ? StudioTokens.mobiBlue
                                              : StudioTokens.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                '+${_files[i].$2}',
                                                style: StudioTheme.mono(
                                                  size: 11,
                                                  color: StudioTokens.emerald,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                '-${_files[i].$3}',
                                                style: StudioTheme.mono(
                                                  size: 11,
                                                  color: StudioTokens.crimson,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _files[i].$5
                                                  ? StudioTokens.emeraldSoft
                                                  : StudioTokens.amberSoft,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              _files[i].$4,
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: _files[i].$5
                                                    ? StudioTokens.emerald
                                                    : StudioTokens.amber,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Security Verification Box
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: StudioTokens.glassSubtle(context),
                          border: Border(
                            top: BorderSide(color: StudioTokens.glassBorder(context)),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 2,
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: const BoxDecoration(
                                gradient: StudioTokens.civicSpectrumGradient,
                              ),
                            ),
                            const Row(
                              children: [
                                CivicShieldCrest(size: 15),
                                SizedBox(width: 6),
                                Text(
                                  'KIỂM TRA BẢO MẬT',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const _CheckRow(
                              'PolicyGate: Đã quét AST & đường dẫn',
                            ),
                            const _CheckRow(
                              'Workspace Jail: Hợp lệ (không vượt root)',
                            ),
                            const _CheckRow(
                              'Quét bí mật / PII: An toàn (0 phát hiện)',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Right Diff Pane
                Expanded(
                  child: Container(
                    color: StudioTokens.glassSurface(context),
                    child: Column(
                      children: [
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: StudioTokens.glassSubtle(context),
                            border: Border(
                              bottom:
                                  BorderSide(color: StudioTokens.glassBorder(context)),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _files[_selectedFile].$1,
                                style: StudioTheme.mono(
                                  size: 12,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              const Text(
                                'Bản gốc trên đĩa  |  Bản đề xuất bởi pi-acp',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: StudioTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _splitView
                              ? Row(
                                  children: [
                                    Expanded(
                                      child: ListView(
                                        children: [
                                          for (final l in _oldLines)
                                            _DiffLineRow(
                                              lineNo: l.$1,
                                              marker: l.$2,
                                              code: l.$3,
                                            ),
                                        ],
                                      ),
                                    ),
                                    VerticalDivider(
                                      width: 1,
                                      color: StudioTokens.glassBorder(context),
                                    ),
                                    Expanded(
                                      child: ListView(
                                        children: [
                                          for (final l in _newLines)
                                            _DiffLineRow(
                                              lineNo: l.$1,
                                              marker: l.$2,
                                              code: l.$3,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : ListView(
                                  children: [
                                    for (final l in [
                                      ..._oldLines.take(9),
                                      ..._newLines.skip(7),
                                    ])
                                      _DiffLineRow(
                                        lineNo: l.$1,
                                        marker: l.$2,
                                        code: l.$3,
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
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 14, color: StudioTokens.emerald),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11.5,
                color: StudioTokens.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiffLineRow extends StatelessWidget {
  const _DiffLineRow({
    required this.lineNo,
    required this.marker,
    required this.code,
  });

  final int lineNo;
  final String marker;
  final String code;

  @override
  Widget build(BuildContext context) {
    final isAdd = marker == '+';
    final isDel = marker == '-';
    final bg = isAdd
        ? StudioTokens.emeraldSoft
        : isDel
            ? StudioTokens.crimsonSoft
            : Colors.transparent;
    final fg = isAdd
        ? StudioTokens.emeraldText
        : isDel
            ? StudioTokens.crimsonText
            : StudioTokens.textSecondary;

    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            child: Text(
              '$lineNo $marker',
              textAlign: TextAlign.right,
              style: StudioTheme.mono(
                size: 11.5,
                color: isAdd
                    ? StudioTokens.emerald
                    : isDel
                        ? StudioTokens.crimson
                        : StudioTokens.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              code,
              style: StudioTheme.mono(size: 12.5, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
