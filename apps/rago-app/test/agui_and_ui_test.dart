import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rago_app/app/layout/studio_desktop_shell.dart';
import 'package:rago_app/app/theme/studio_theme.dart';
import 'package:rago_app/app/theme/studio_tokens.dart';
import 'package:rago_app/app/widgets/markdown_document_view.dart';
import 'package:rago_app/core/agui/agui_events.dart';
import 'package:rago_app/core/daemon/daemon_sidecar.dart';
import 'package:rago_app/core/daemon/studio_providers.dart';
import 'package:rago_app/features/infra/inference_storage_sync_screen.dart';
import 'package:rago_app/features/infra/mcp_servers_registry_screen.dart';
import 'package:rago_app/features/infra/skills_plugins_screen.dart';
import 'package:rago_app/features/notebooks/document_chunk_inspector_screen.dart';
import 'package:rago_app/features/notebooks/notebook_detail_screen.dart';
import 'package:rago_app/features/notebooks/notebooks_dashboard_screen.dart';
import 'package:rago_app/features/onboarding/vault_unlock_screen.dart';
import 'package:rago_app/features/onboarding/workspace_switcher_screen.dart';
import 'package:rago_app/features/security/audit_log_export_screen.dart';
import 'package:rago_app/features/security/live_session_pii_vault_screen.dart';
import 'package:rago_app/features/security/policygate_rules_editor_screen.dart';
import 'package:rago_app/features/workspace/split_multi_agent_screen.dart';
import 'package:rago_app/features/workspace/templates_slash_library_screen.dart';
import 'package:rago_app/features/workspace/workspace_files_screen.dart';
import 'package:rago_app/main.dart';

void main() {
  test('AgUiWireEvent parses UTF-8 Vietnamese SSE frames cleanly', () {
    const line =
        'data: {"type":"TEXT_MESSAGE_CONTENT","messageId":"m1","delta":"Điều 18 Luật AI 134/2025"}';
    final evt = AgUiWireEvent.tryParseSseLine(line);
    expect(evt, isA<AgUiTextDelta>());
    expect((evt as AgUiTextDelta).delta, 'Điều 18 Luật AI 134/2025');
  });

  test('Civic Ledger classification tokens match Stitch palette', () {
    final noiBo = StudioTokens.classificationStyle('NỘI BỘ');
    expect(noiBo.fg, StudioTokens.mobiBlue);
    final mat = StudioTokens.classificationStyle('MẬT');
    expect(mat.fg, StudioTokens.civicRed);
  });

  test('DaemonBootstrapHandle parses rago-daemon --local JSON handshake', () {
    const line =
        '{"event":"rago_daemon_ready","url":"http://127.0.0.1:54321","port":54321,"token":"rago_abc123","pid":999}';
    final h = DaemonBootstrapHandle.tryParseStdoutLine(line);
    expect(h, isNotNull);
    expect(h!.url, 'http://127.0.0.1:54321');
    expect(h.port, 54321);
    expect(h.token, 'rago_abc123');
    expect(h.pid, 999);
    expect(DaemonBootstrapHandle.tryParseStdoutLine('not json'), isNull);
  });

  testWidgets('Renders Desktop 1280x853 Persistent Shell & 3-pane workspace without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 853);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: RagoStudioApp()));
    await tester.pump();
    expect(find.text('GovAgent Studio'), findsWidgets);
    expect(find.text('NỘI BỘ'), findsWidgets);
    expect(find.text('Trích dẫn'), findsOneWidget);
    // Clean 5-group persistent sidebar
    expect(find.text('Không gian làm việc'), findsOneWidget);
    expect(find.text('Sổ tay tri thức'), findsOneWidget);
    expect(find.text('Thư viện mẫu'), findsOneWidget);
    expect(find.text('Nhật ký & Chính sách'), findsOneWidget);
    expect(find.text('Hệ thống'), findsOneWidget);
  });

  testWidgets('Persistent Desktop Shell cross-navigation works seamlessly across all 5 sections',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 853);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: RagoStudioApp()));
    await tester.pump(const Duration(milliseconds: 120));

    // 1. Navigate to Sổ tay tri thức (09) -> Left Rail stays visible!
    await tester.tap(find.text('Sổ tay tri thức'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Sổ tay Tri thức Cục bộ (MCP)'), findsOneWidget);
    expect(find.text('Hệ thống'), findsOneWidget);

    // 2. Navigate to Thư viện mẫu (08) -> Pick template -> Pre-fills chat composer in (04)!
    await tester.tap(find.text('Thư viện mẫu'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Thư viện Lệnh nhanh & Mẫu báo cáo công vụ'), findsOneWidget);
    await tester.tap(find.text('Nạp vào phiên làm việc →'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.textContaining('Nghị định 30/2020/NĐ-CP'), findsOneWidget);

    // 3. Navigate via collapsible Nhật ký & Chính sách -> 15 -> 14 -> 16
    await tester.tap(find.text('Nhật ký kiểm toán'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      find.text('Nhật ký Kiểm toán Bảo mật Chống giả mạo (Tamper-Evident)'),
      findsOneWidget,
    );
    await tester.tap(find.text('Kho PII phiên'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('<CCCD_1>'), findsOneWidget);
    await tester.tap(find.text('Quy tắc PolicyGate & DLP'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      find.text('Bộ nhận diện Dữ liệu Cá nhân Việt Nam (Regex/NER)'),
      findsOneWidget,
    );

    // 4. Navigate to Hệ thống (17 -> 18 -> 19 -> Motion 60fps via shared SystemInfraTabBar)
    await tester.tap(find.text('Hệ thống'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Quản lý Agent ACP cục bộ & từ xa'), findsOneWidget);

    await tester.tap(find.text('Máy chủ MCP'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Đăng ký Máy chủ MCP & Trình soi Công cụ'), findsOneWidget);

    await tester.tap(find.text('Mô hình & Đồng bộ'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      find.text('Hạ tầng Suy luận, Lưu trữ Mã hóa & Đồng bộ Di động'),
      findsOneWidget,
    );

    await tester.tap(find.text('Hiệu ứng 60fps'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      find.text('1. Loé sáng Dần & Kết tinh Nội dung (Aurora De-blur)'),
      findsOneWidget,
    );

    // Verify Light <-> Dark Liquid Glass toggle and Low-Power fallback toggle
    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bolt_rounded));
    await tester.pump(const Duration(milliseconds: 120));
  });

  testWidgets('Renders Mobile 390x844 Companion with chat input, citation sheet & Approvals tab',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: RagoStudioApp()));
    await tester.pump();
    expect(find.text('Trò chuyện'), findsOneWidget);
    expect(find.text('Sổ tay'), findsOneWidget);
    expect(find.text('Phê duyệt'), findsOneWidget);

    // Mobile chat composer input must be present and usable
    final mobileInput = find.byType(TextField);
    expect(mobileInput, findsOneWidget);
    await tester.enterText(mobileInput, 'Tóm tắt Điều 18 Luật AI');
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Tóm tắt Điều 18 Luật AI'), findsOneWidget);

    // Open citation sheet
    await tester.tap(find.text('[1] Xem trích dẫn').first);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Trích dẫn nguồn [1]'), findsOneWidget);

    await tester.tap(find.text('Phê duyệt'));
    await tester.pump();
    expect(find.text('Phê duyệt Bảo mật'), findsOneWidget);
    expect(find.text('Cho phép 1 lần'), findsWidgets);
  });

  testWidgets('Phase 4 Mobile Screens 22, 23, 24 (Notebooks Reader, Quick Capture, Security Lock & Kill Switch)',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: RagoStudioApp()));
    await tester.pump(const Duration(milliseconds: 120));

    // 1. Tab Sổ tay -> Screen 22 (Mobile Notebooks Reader + Accordion + Masked/Original)
    await tester.tap(find.text('Sổ tay'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Sổ tay Tri thức'), findsOneWidget);
    expect(find.text('+ Nạp nhanh'), findsOneWidget);

    // 2. Open Screen 23 (Quick Capture & OCR Upload)
    await tester.tap(find.text('+ Nạp nhanh'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Chụp & Nạp tài liệu'), findsOneWidget);
    expect(find.text('CÔNG VĂN SỐ 412/UBND-VX'), findsOneWidget);

    // 3. Open Screen 24 (Connection, Biometric Lock & Remote Kill Switch)
    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Kết nối & Khóa bảo mật'), findsOneWidget);
    expect(find.text('Máy trạm: Surface Go 2 — Văn phòng Cục'), findsOneWidget);
  });

  testWidgets('Renders Phase 2 Screens 09-12 cleanly inside Desktop Shell',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 853);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    var openedDetail = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: StudioTheme.light(),
          home: Scaffold(
            body: NotebooksDashboardScreen(
              onBackToWorkspace: () {},
              onOpenNotebookDetail: () => openedDetail = true,
              onOpenOcrQueue: () {},
              onOpenAcpManager: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Văn bản Luật AI 2025–2026'), findsWidgets);
    await tester.tap(find.text('Văn bản Luật AI 2025–2026').first);
    await tester.pump(const Duration(milliseconds: 120));
    expect(openedDetail, isTrue);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: StudioTheme.light(),
          home: Scaffold(
            body: NotebookDetailScreen(
              onBackToNotebooks: () {},
              onOpenChunkInspector: () {},
              onOpenOcrQueue: () {},
              onOpenChat: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Hỏi đáp với Sổ tay này'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: StudioTheme.light(),
          home: Scaffold(
            body: DocumentChunkInspectorScreen(
              onBackToDetail: () {},
              onInsertCitationToChat: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Nghi_dinh_142_2026_ND_CP.pdf'), findsOneWidget);
    await tester.tap(find.text('Bản gốc cục bộ'));
    await tester.pump(const Duration(milliseconds: 120));
  });

  testWidgets('Renders Phase 3 Flow 1 Screens 02 & 03 (Vault Unlock & Workspace Switcher) cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 853);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    var unlocked = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: StudioTheme.light(),
          home: VaultUnlockScreen(
            onBackToSetup: () {},
            onUnlocked: () => unlocked = true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Mở khóa Kho dữ liệu mã hóa'), findsOneWidget);
    await tester.tap(find.text('Mở khóa & Khởi động lõi bảo mật'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(unlocked, isTrue);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: StudioTheme.light(),
          home: WorkspaceSwitcherScreen(
            onOpenWorkspace: () {},
            onLockVault: () {},
            onOpenSettings: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Chọn Không gian làm việc'), findsOneWidget);
    expect(find.text('Hồ sơ Hạ tầng An ninh Mạng Q1'), findsOneWidget);
  });

  testWidgets('Renders Phase 3 Screens 07, 08, 14, 15, 16, 18, 19 cleanly without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 853);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final widget in [
      SplitMultiAgentScreen(onCloseCompare: () {}),
      TemplatesSlashLibraryScreen(onUseTemplateInChat: () {}),
      LiveSessionPiiVaultScreen(
        onBackToWorkspace: () {},
        onOpenAuditLog: () {},
        onOpenPolicyGate: () {},
      ),
      AuditLogExportScreen(
        onBackToWorkspace: () {},
        onOpenPiiVault: () {},
        onOpenPolicyGate: () {},
      ),
      PolicyGateRulesEditorScreen(
        onBackToWorkspace: () {},
        onOpenAuditLog: () {},
      ),
      McpServersRegistryScreen(onNavigate: (_) {}),
      InferenceStorageSyncScreen(onNavigate: (_) {}),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: StudioTheme.light(),
            home: StudioDesktopShell(
              activeRoute: StudioRoute.mainWorkspace,
              onNavigate: (_) {},
              child: widget,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
    }
  });

  testWidgets('Renders Workspace File Browser & GFM Markdown Viewer cleanly without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 853);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final headings = extractMarkdownHeadings(
      '# Tiêu đề chính\n## Mục 1\n```md\n# Không phải heading\n```\n### Mục 1.1\n',
    );
    expect(headings.length, 3);
    expect(headings[0].text, 'Tiêu đề chính');
    expect(headings[2].level, 3);

    var attached = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: StudioTheme.light(),
          home: StudioDesktopShell(
            activeRoute: StudioRoute.workspaceFiles,
            onNavigate: (_) {},
            child: WorkspaceFilesScreen(
              onAttachToChat: () => attached = true,
              onOpenOcrQueue: () {},
              onSwitchWorkspace: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Trình duyệt Tệp'), findsOneWidget);
    expect(find.text('Markdown'), findsOneWidget);
    await tester.tap(find.text('Che PII'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.text('Mã gốc'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.text('Hỏi Agent'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(attached, isTrue);
  });

  testWidgets('Chat renders complex agy acp Markdown and long shell tool names without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 853);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final ctrl = container.read(studioProvider.notifier);
    ctrl.state = ctrl.state.copyWith(
      messages: [
        const ChatEntry(
          id: 'u_md',
          role: 'user',
          text: 'Tóm tắt cấu trúc dự án giúp tôi',
        ),
        const ChatEntry(
          id: 'a_md',
          role: 'assistant',
          agentLabel: 'agy',
          thinkingSteps: ['Kiểm tra cấu trúc Cargo.toml và apps/'],
          toolName:
              'ls -la && for f in README.md package.json pyproject.toml go.mod Cargo.toml; do if [ -f "\$f" ]; then head -n 40 "\$f"; fi; done',
          toolOutput: '{"exitCode": 0}',
          toolDurationMs: 142,
          text: '## Tổng quan dự án\n\n'
              'Thư mục hiện tại là [`/Users/kienvt/Workspace/SRC/rago-studio`](file:///Users/kienvt/Workspace/SRC/rago-studio).\n\n'
              '| Thành phần | Công nghệ |\n'
              '| --- | --- |\n'
              '| `apps/rago-daemon` | **Rust / Axum** |\n'
              '| `apps/rago-app` | **Flutter 3.50** |\n\n'
              '```bash\n'
              'cargo run -p rago-daemon -- --no-auth\n'
              '```',
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RagoStudioApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.textContaining('Tổng quan dự án'), findsOneWidget);
    expect(find.textContaining('cargo run -p rago-daemon'), findsOneWidget);
  });

  testWidgets('Renders Skills, Plugins & Permission Modes Settings screen cleanly without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 853);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: StudioTheme.light(),
          home: StudioDesktopShell(
            activeRoute: StudioRoute.skillsPlugins,
            onNavigate: (_) {},
            child: SkillsPluginsScreen(onNavigate: (_) {}),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      find.text('Phân quyền thực thi, Skills (SKILL.md) & Plugins'),
      findsOneWidget,
    );
    expect(find.text('Tự động (Auto)'), findsOneWidget);
    await tester.tap(find.text('Tự động (Auto)'));
    await tester.pump(const Duration(milliseconds: 120));
  });
}
