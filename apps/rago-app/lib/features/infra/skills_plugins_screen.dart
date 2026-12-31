import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/layout/studio_desktop_shell.dart';
import '../../app/theme/studio_theme.dart';
import '../../app/theme/studio_tokens.dart';
import '../../app/widgets/liquid_glass.dart';
import '../../app/widgets/markdown_document_view.dart';
import '../../core/daemon/studio_api_client.dart';
import '../../core/daemon/studio_providers.dart';

/// Settings screen for Skills (`SKILL.md`), Plugins/Gateways, and Default Execution
/// Permission Modes (`default` | `plan` | `accept_edits` | `auto`).
class SkillsPluginsScreen extends ConsumerStatefulWidget {
  const SkillsPluginsScreen({
    super.key,
    required this.onNavigate,
  });

  final ValueChanged<StudioRoute> onNavigate;

  @override
  ConsumerState<SkillsPluginsScreen> createState() =>
      _SkillsPluginsScreenState();
}

class _SkillsPluginsScreenState extends ConsumerState<SkillsPluginsScreen> {
  String _skillSearch = '';
  String? _selectedSkillId;
  String? _selectedSkillMarkdown;
  bool _loadingMarkdown = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(studioProvider.notifier).refreshSkillsAndPlugins(),
    );
  }

  Future<void> _selectSkill(SkillEntryModel skill) async {
    setState(() {
      _selectedSkillId = skill.id;
      _loadingMarkdown = true;
    });
    final md =
        await ref.read(studioProvider.notifier).readSkillMarkdown(skill.id);
    if (!mounted) return;
    setState(() {
      _selectedSkillMarkdown = md ?? skill.contentPreview;
      _loadingMarkdown = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(studioProvider);
    final ctrl = ref.read(studioProvider.notifier);
    final g = GlassPalette.of(context);

    final filteredSkills = s.skills.where((sk) {
      if (_skillSearch.trim().isEmpty) return true;
      final q = _skillSearch.trim().toLowerCase();
      return sk.name.toLowerCase().contains(q) ||
          sk.description.toLowerCase().contains(q) ||
          sk.scope.toLowerCase().contains(q);
    }).toList();

    final enabledSkillCount = s.skills.where((e) => e.enabled).length;

    return ColoredBox(
      color: Colors.transparent,
      child: Column(
        children: [
          SystemInfraTabBar(
            activeRoute: StudioRoute.skillsPlugins,
            onNavigate: widget.onNavigate,
          ),

          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: StudioTokens.glassSubtle(context),
              border: Border(
                bottom: BorderSide(color: StudioTokens.glassBorder(context)),
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Phân quyền thực thi, Skills (SKILL.md) & Plugins',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: g.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Quản lý chế độ tự duyệt / HITL, các Skill cục bộ quét từ Workspace & hệ thống, và Plugin bảo mật/MCP',
                      style: TextStyle(fontSize: 12.5, color: g.textSecondary),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    ctrl.refreshSkillsAndPlugins();
                    ctrl.refreshActiveAgentOptions(forceRefresh: true);
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 15),
                  label: const Text('Quét lại Skills & Models'),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. EXECUTION PERMISSION PROFILES
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 17,
                        color: StudioTokens.mobiBlue,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Chế độ Phân quyền thực thi mặc định (Permission Mode)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: g.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: StudioTokens.mobiBlueSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Lưu ý Zero-Trust: Ngay cả khi bật "Tự động (Auto — không cần duyệt)", 3 hàng rào cứng vẫn LUÔN hoạt động: (1) WorkspaceJail không thoát thư mục dự án, (2) PolicyGate chặn .env / *.pem / rm -rf /, (3) Air-Gap khóa cloud ACP với dữ liệu MẬT & ghi vết đầy đủ vào BLAKE3 Audit.',
                      style: TextStyle(
                        fontSize: 12,
                        color: StudioTokens.mobiBlue,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth >= 900 ? 4 : 2;
                      final cardW = (c.maxWidth - (cols - 1) * 12) / cols;
                      const profiles = [
                        (
                          'default',
                          'Hỏi duyệt HITL',
                          'An toàn tối đa: hỏi xác nhận trước khi sửa tệp hoặc chạy lệnh shell.',
                          Icons.shield_outlined,
                          StudioTokens.mobiBlue,
                        ),
                        (
                          'plan',
                          'Chỉ đọc (Plan)',
                          'Chặn cứng ghi tệp & chạy shell; chỉ đọc code, phân tích và lập kế hoạch.',
                          Icons.visibility_outlined,
                          StudioTokens.piiViolet,
                        ),
                        (
                          'accept_edits',
                          'Tự duyệt sửa tệp',
                          'Tự cho phép sửa tệp trong WorkspaceJail; vẫn hỏi duyệt khi chạy lệnh shell.',
                          Icons.edit_note_rounded,
                          StudioTokens.emerald,
                        ),
                        (
                          'auto',
                          'Tự động (Auto)',
                          'Không cần bấm duyệt HITL cho lệnh & sửa tệp an toàn trong WorkspaceJail.',
                          Icons.bolt_rounded,
                          StudioTokens.amber,
                        ),
                      ];
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final p in profiles)
                            SizedBox(
                              width: cardW,
                              child: _PermissionModeCard(
                                title: p.$2,
                                description: p.$3,
                                icon: p.$4,
                                accent: p.$5,
                                selected: s.permissionMode == p.$1,
                                onTap: () => ctrl.setPermissionMode(
                                  p.$1,
                                  persistDefault: true,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // 2. SKILLS (SKILL.md) DISCOVERED ON DISK
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_outlined,
                        size: 17,
                        color: StudioTokens.mobiBlue,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Skills đã phát hiện (${s.skills.length} • đang bật $enabledSkillCount)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: g.textPrimary,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        height: 32,
                        child: TextField(
                          onChanged: (v) => setState(() => _skillSearch = v),
                          style: TextStyle(fontSize: 12, color: g.textPrimary),
                          decoration: const InputDecoration(
                            hintText: 'Lọc theo tên / phạm vi...',
                            prefixIcon: Icon(Icons.search, size: 15),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 0),
                            hoverColor: Colors.transparent,
                            focusColor: Colors.transparent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tự động quét SKILL.md từ <workspace>/.rago/skills, .agents/skills, .claude/skills và ~/.gemini/config/skills. Bật công tắc để tự động nạp hướng dẫn Skill vào ngữ cảnh Agent.',
                    style: TextStyle(fontSize: 12, color: g.textSecondary),
                  ),
                  const SizedBox(height: 12),

                  if (filteredSkills.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: StudioTokens.glassSurface(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: StudioTokens.glassBorder(context),
                        ),
                      ),
                      child: Text(
                        s.daemonConnected
                            ? 'Chưa phát hiện tệp SKILL.md nào khớp bộ lọc. Bạn có thể tạo thư mục .rago/skills/<ten-skill>/SKILL.md trong Workspace để tự động hiển thị tại đây.'
                            : 'Khởi chạy rago-daemon (127.0.0.1:8787) để tự động quét toàn bộ SKILL.md trên máy của bạn.',
                        style: TextStyle(fontSize: 12.5, color: g.textSecondary),
                      ),
                    )
                  else
                    Container(
                      height: 320,
                      decoration: BoxDecoration(
                        color: StudioTokens.glassSurface(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: StudioTokens.glassBorder(context),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 340,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(10),
                              itemCount: filteredSkills.length,
                              separatorBuilder: (context, idx) =>
                                  Divider(height: 1, color: g.divider),
                              itemBuilder: (context, idx) {
                                final sk = filteredSkills[idx];
                                final isSel = _selectedSkillId == sk.id;
                                return InkWell(
                                  onTap: () => _selectSkill(sk),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSel
                                          ? StudioTokens.mobiBlue
                                              .withValues(alpha: 0.12)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      sk.name,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: g.textPrimary,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  _ScopeChip(scope: sk.scope),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                sk.description,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: g.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Switch(
                                          value: sk.enabled,
                                          onChanged: (_) =>
                                              ctrl.toggleSkill(sk.id),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          VerticalDivider(width: 1, color: g.divider),
                          Expanded(
                            child: _loadingMarkdown
                                ? const Center(
                                    child: CircularProgressIndicator(),
                                  )
                                : _selectedSkillMarkdown == null
                                    ? Center(
                                        child: Text(
                                          'Chọn một Skill bên trái để xem hướng dẫn SKILL.md',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: g.textMuted,
                                          ),
                                        ),
                                      )
                                    : SingleChildScrollView(
                                        padding: const EdgeInsets.all(16),
                                        child: MarkdownDocumentView(
                                          markdown: _selectedSkillMarkdown!,
                                        ),
                                      ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  // 3. PLUGINS & SECURITY EXTENSIONS
                  Row(
                    children: [
                      const Icon(
                        Icons.extension_outlined,
                        size: 17,
                        color: StudioTokens.mobiBlue,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Plugins, Công cụ lõi & Cổng tích hợp (${s.plugins.length})',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: g.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth >= 820 ? 2 : 1;
                      final w = cols == 2 ? (c.maxWidth - 12) / 2 : c.maxWidth;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final pl in s.plugins)
                            SizedBox(
                              width: w,
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: StudioTokens.glassSurface(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: StudioTokens.glassBorder(context),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  pl.name,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: g.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: pl.locked
                                                      ? StudioTokens.emeraldSoft
                                                      : StudioTokens
                                                          .mobiBlueSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(999),
                                                ),
                                                child: Text(
                                                  pl.category,
                                                  style: StudioTheme.mono(
                                                    size: 10,
                                                    color: pl.locked
                                                        ? StudioTokens.emerald
                                                        : StudioTokens.mobiBlue,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            pl.description,
                                            style: TextStyle(
                                              fontSize: 12,
                                              height: 1.45,
                                              color: g.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'v${pl.version} • ${pl.status}',
                                            style: StudioTheme.mono(
                                              size: 10.5,
                                              color: g.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    if (pl.locked)
                                      const Tooltip(
                                        message:
                                            'Hàng rào bảo mật lõi bắt buộc bật',
                                        child: Padding(
                                          padding: EdgeInsets.all(6),
                                          child: Icon(
                                            Icons.lock_rounded,
                                            size: 18,
                                            color: StudioTokens.emerald,
                                          ),
                                        ),
                                      )
                                    else
                                      Switch(
                                        value: pl.enabled,
                                        onChanged: (_) =>
                                            ctrl.togglePlugin(pl.id),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionModeCard extends StatelessWidget {
  const _PermissionModeCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: g.isDark ? 0.20 : 0.10)
              : StudioTokens.glassSurface(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : StudioTokens.glassBorder(context),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: g.textPrimary,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 16, color: accent),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.45,
                color: g.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({required this.scope});

  final String scope;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (scope) {
      'workspace' => ('Workspace', StudioTokens.mobiBlueSoft, StudioTokens.mobiBlue),
      'user' => ('User', StudioTokens.emeraldSoft, StudioTokens.emerald),
      _ => ('Built-in', StudioTokens.bgSubtle, StudioTokens.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: StudioTheme.mono(size: 9.5, weight: FontWeight.w600, color: fg),
      ),
    );
  }
}
