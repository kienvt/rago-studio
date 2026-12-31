import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/civic_crest.dart';
import '../../core/daemon/governance_providers.dart';
import '../../core/daemon/studio_providers.dart';

/// Screen `08-templates-slash-library` — Prompt Templates & Slash Commands Library
/// Hosted inside persistent `StudioDesktopShell`.
class TemplatesSlashLibraryScreen extends ConsumerStatefulWidget {
  const TemplatesSlashLibraryScreen({
    super.key,
    required this.onUseTemplateInChat,
  });

  final VoidCallback onUseTemplateInChat;

  @override
  ConsumerState<TemplatesSlashLibraryScreen> createState() =>
      _TemplatesSlashLibraryScreenState();
}

class _TemplatesSlashLibraryScreenState
    extends ConsumerState<TemplatesSlashLibraryScreen> {
  String _selectedCategory = 'Tất cả mẫu';
  int _selectedIdx = 0;
  final _agencyCtrl =
      TextEditingController(text: 'Cục An toàn Thông tin — Bộ Công an');
  final _subjectCtrl = TextEditingController(
    text: 'Báo cáo đánh giá tác động dữ liệu cá nhân & tuân thủ Luật AI 134/2025',
  );
  String _selectedNotebook = 'Văn bản Luật AI 2025–2026';

  @override
  void dispose() {
    _agencyCtrl.dispose();
    _subjectCtrl.dispose();
    super.dispose();
  }

  String _renderPreview(SlashTemplateModel tpl) {
    return tpl.promptBody
        .replaceAll('{{co_quan_nhan}}', _agencyCtrl.text)
        .replaceAll('{{trich_yeu}}', _subjectCtrl.text)
        .replaceAll('{{so_tay_can_cu}}', _selectedNotebook);
  }

  @override
  Widget build(BuildContext context) {
    final gov = ref.watch(governanceProvider);
    final filtered = gov.templates.where((t) {
      if (_selectedCategory == 'Tất cả mẫu') return true;
      return t.category == _selectedCategory;
    }).toList();
    final safeIdx =
        filtered.isEmpty ? 0 : _selectedIdx.clamp(0, filtered.length - 1);
    final active = filtered.isEmpty ? gov.templates.first : filtered[safeIdx];

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          // Section Sub-header (40px)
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
                  Icons.library_books_outlined,
                  size: 16,
                  color: StudioTokens.mobiBlue,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Thư viện Lệnh nhanh & Mẫu báo cáo công vụ',
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // 3-Column Body
          Expanded(
            child: Row(
              children: [
                // 1. LEFT CATEGORY RAIL (220px)
                Container(
                  width: 220,
                  decoration: BoxDecoration(
                    color: StudioTokens.glassSurface(context),
                    border: Border(
                      right: BorderSide(color: StudioTokens.glassBorder(context)),
                    ),
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      const Text(
                        'DANH MỤC MẪU',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: StudioTokens.textMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final cat in const [
                        ('Tất cả mẫu', 6),
                        ('Lệnh hệ thống (/)', 1),
                        ('Văn bản hành chính công', 3),
                        ('Kiểm duyệt mã & Bảo mật', 2),
                      ])
                        InkWell(
                          onTap: () => setState(() {
                            _selectedCategory = cat.$1;
                            _selectedIdx = 0;
                          }),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedCategory == cat.$1
                                  ? StudioTokens.mobiBlueSoft
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    cat.$1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: _selectedCategory == cat.$1
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: _selectedCategory == cat.$1
                                          ? StudioTokens.mobiBlue
                                          : StudioTokens.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  '(${cat.$2})',
                                  style: StudioTheme.mono(
                                    size: 11,
                                    color: StudioTokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // 2. CENTER TEMPLATE CARDS LIST
                Expanded(
                  flex: 5,
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      const Text(
                        'Chọn lệnh hoặc mẫu văn bản để xem trước cấu trúc biến và nạp vào phiên làm việc.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: StudioTokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (var i = 0; i < filtered.length; i++)
                        _TemplateCard(
                          tpl: filtered[i],
                          selected: i == safeIdx,
                          onTap: () => setState(() => _selectedIdx = i),
                        ),
                    ],
                  ),
                ),

                // 3. RIGHT LIVE VARIABLE & PROMPT PREVIEW PANE
                Container(
                  width: 390,
                  decoration: BoxDecoration(
                    color: StudioTokens.glassSurface(context),
                    border: Border(
                      left: BorderSide(color: StudioTokens.glassBorder(context)),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: StudioTokens.mobiBlueSoft,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    active.slashCommand,
                                    style: StudioTheme.mono(
                                      size: 12.5,
                                      weight: FontWeight.w700,
                                      color: StudioTokens.mobiBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ClassificationBadge(label: active.classification),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              active.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Divider(height: 22),
                            const Text(
                              'Biến đầu vào mẫu',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _agencyCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Cơ quan nhận',
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _subjectCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Trích yếu nội dung',
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedNotebook,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Sổ tay căn cứ',
                                isDense: true,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Văn bản Luật AI 2025–2026',
                                  child: Text(
                                    'Văn bản Luật AI 2025–2026',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value:
                                      'Nghị định 30/2020/NĐ-CP về công tác văn thư',
                                  child: Text(
                                    'Nghị định 30/2020/NĐ-CP về công tác văn thư',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Quy chế bảo mật & Kho PII nội bộ',
                                  child: Text(
                                    'Quy chế bảo mật & Kho PII nội bộ',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedNotebook = v);
                                }
                              },
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Nội dung Prompt chuẩn (xem trước)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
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
                              child: SelectableText(
                                _renderPreview(active),
                                style: StudioTheme.mono(size: 11.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: StudioTokens.glassBorder(context)),
                          ),
                        ),
                        child: FilledButton.icon(
                          onPressed: () {
                            ref
                                .read(studioProvider.notifier)
                                .setComposerDraft(_renderPreview(active));
                            widget.onUseTemplateInChat();
                          },
                          icon: const Icon(Icons.send_outlined, size: 16),
                          label: const Text('Nạp vào phiên làm việc →'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(38),
                          ),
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
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.tpl,
    required this.selected,
    required this.onTap,
  });

  final SlashTemplateModel tpl;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: StudioTokens.glassSurface(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? StudioTokens.mobiBlue : StudioTokens.borderDefault,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  tpl.slashCommand,
                  style: StudioTheme.mono(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: StudioTokens.mobiBlue,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: StudioTokens.glassSubtle(context),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    tpl.badge,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: StudioTokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              tpl.title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              tpl.description,
              style: const TextStyle(
                fontSize: 12.5,
                color: StudioTokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
