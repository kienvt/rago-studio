import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/layout/studio_desktop_shell.dart';
import 'app/theme/studio_theme.dart';
import 'app/theme/studio_tokens.dart';
import 'app/widgets/liquid_glass.dart';
import 'core/daemon/studio_providers.dart';
import 'features/infra/acp_agents_manager_screen.dart';
import 'features/infra/inference_storage_sync_screen.dart';
import 'features/infra/mcp_servers_registry_screen.dart';
import 'features/infra/motion_preview_screen.dart';
import 'features/infra/skills_plugins_screen.dart';
import 'features/mobile/mobile_companion_shell.dart';
import 'features/notebooks/document_chunk_inspector_screen.dart';
import 'features/notebooks/ingestion_ocr_queue_screen.dart';
import 'features/notebooks/notebook_detail_screen.dart';
import 'features/notebooks/notebooks_dashboard_screen.dart';
import 'features/onboarding/setup_wizard_screen.dart';
import 'features/onboarding/vault_unlock_screen.dart';
import 'features/onboarding/workspace_switcher_screen.dart';
import 'features/security/audit_log_export_screen.dart';
import 'features/security/live_session_pii_vault_screen.dart';
import 'features/security/policygate_rules_editor_screen.dart';
import 'features/workspace/diff_file_review_screen.dart';
import 'features/workspace/main_workspace_screen.dart';
import 'features/workspace/new_session_picker_screen.dart';
import 'features/workspace/split_multi_agent_screen.dart';
import 'features/workspace/templates_slash_library_screen.dart';
import 'features/workspace/workspace_files_screen.dart';

void main() {
  runApp(const ProviderScope(child: RagoStudioApp()));
}

class RagoStudioApp extends ConsumerWidget {
  const RagoStudioApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(studioProvider);
    return MaterialApp(
      title: 'GovAgent Studio — RAGO Studio',
      debugShowCheckedModeBanner: false,
      theme: StudioTheme.light(),
      darkTheme: StudioTheme.dark(),
      themeMode: s.darkMode ? ThemeMode.dark : ThemeMode.light,
      home: const _AdaptiveStudioRoot(),
    );
  }
}

class _AdaptiveStudioRoot extends StatefulWidget {
  const _AdaptiveStudioRoot();

  @override
  State<_AdaptiveStudioRoot> createState() => _AdaptiveStudioRootState();
}

class _AdaptiveStudioRootState extends State<_AdaptiveStudioRoot> {
  StudioRoute _route = StudioRoute.mainWorkspace;

  void _go(StudioRoute r) => setState(() => _route = r);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Mobile viewport (< 920px): render Mobile Companion Shell (390×844)
        if (constraints.maxWidth < StudioTokens.desktopBreakpoint) {
          return const MobileCompanionShell();
        }

        // Flow 1 (Full-screen Onboarding & Security Entry — over LiquidGlassBackdrop)
        if (_route == StudioRoute.setupWizard) {
          return LiquidGlassBackdrop(
            child: SetupWizardScreen(
              onContinue: () => _go(StudioRoute.vaultUnlock),
            ),
          );
        }
        if (_route == StudioRoute.vaultUnlock) {
          return LiquidGlassBackdrop(
            child: VaultUnlockScreen(
              onBackToSetup: () => _go(StudioRoute.setupWizard),
              onUnlocked: () => _go(StudioRoute.workspaceSwitcher),
            ),
          );
        }
        if (_route == StudioRoute.workspaceSwitcher) {
          return LiquidGlassBackdrop(
            child: WorkspaceSwitcherScreen(
              onOpenWorkspace: () => _go(StudioRoute.mainWorkspace),
              onLockVault: () => _go(StudioRoute.vaultUnlock),
              onOpenSettings: () => _go(StudioRoute.inferenceStorageSync),
            ),
          );
        }
        if (_route == StudioRoute.mobilePreview) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: LiquidGlassBackdrop(
              child: Center(
                child: Container(
                  width: 396,
                  height: 844,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(42),
                    border: Border.all(
                      color: const Color(0x66FFFFFF),
                      width: 3,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x330A2540),
                        blurRadius: 40,
                        offset: Offset(0, 18),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: MobileCompanionShell(
                    onExitPreview: () => _go(StudioRoute.mainWorkspace),
                  ),
                ),
              ),
            ),
          );
        }

        // Flows 2–5: Persistent Desktop App Shell (Top Bar + 5-section Left Rail)
        final Widget page = switch (_route) {
          StudioRoute.mainWorkspace => MainWorkspaceScreen(
              onOpenNewSession: () => _go(StudioRoute.newSessionPicker),
              onOpenDiffReview: () => _go(StudioRoute.diffFileReview),
              onOpenSplitCompare: () => _go(StudioRoute.splitMultiAgent),
              onOpenTemplatesLibrary: () => _go(StudioRoute.templatesLibrary),
              onOpenChunkInspector: () =>
                  _go(StudioRoute.documentChunkInspector),
              onOpenWorkspaceFiles: () => _go(StudioRoute.workspaceFiles),
              onOpenSkillsPlugins: () => _go(StudioRoute.skillsPlugins),
            ),
          StudioRoute.workspaceFiles => WorkspaceFilesScreen(
              onAttachToChat: () => _go(StudioRoute.mainWorkspace),
              onOpenOcrQueue: () => _go(StudioRoute.ingestionOcrQueue),
              onSwitchWorkspace: () => _go(StudioRoute.workspaceSwitcher),
            ),
          StudioRoute.newSessionPicker => NewSessionPickerScreen(
              onClose: () => _go(StudioRoute.mainWorkspace),
            ),
          StudioRoute.diffFileReview => DiffFileReviewScreen(
              onBack: () => _go(StudioRoute.mainWorkspace),
            ),
          StudioRoute.splitMultiAgent => SplitMultiAgentScreen(
              onCloseCompare: () => _go(StudioRoute.mainWorkspace),
            ),
          StudioRoute.templatesLibrary => TemplatesSlashLibraryScreen(
              onUseTemplateInChat: () => _go(StudioRoute.mainWorkspace),
            ),
          StudioRoute.notebooksDashboard => NotebooksDashboardScreen(
              onBackToWorkspace: () => _go(StudioRoute.mainWorkspace),
              onOpenNotebookDetail: () => _go(StudioRoute.notebookDetail),
              onOpenOcrQueue: () => _go(StudioRoute.ingestionOcrQueue),
              onOpenAcpManager: () => _go(StudioRoute.acpAgentsManager),
            ),
          StudioRoute.notebookDetail => NotebookDetailScreen(
              onBackToNotebooks: () => _go(StudioRoute.notebooksDashboard),
              onOpenChunkInspector: () =>
                  _go(StudioRoute.documentChunkInspector),
              onOpenOcrQueue: () => _go(StudioRoute.ingestionOcrQueue),
              onOpenChat: () => _go(StudioRoute.mainWorkspace),
            ),
          StudioRoute.documentChunkInspector => DocumentChunkInspectorScreen(
              onBackToDetail: () => _go(StudioRoute.notebookDetail),
              onInsertCitationToChat: () => _go(StudioRoute.mainWorkspace),
            ),
          StudioRoute.ingestionOcrQueue => IngestionOcrQueueScreen(
              onBackToNotebooks: () => _go(StudioRoute.notebooksDashboard),
              onInspectDocument: () => _go(StudioRoute.documentChunkInspector),
            ),
          StudioRoute.liveSessionPiiVault => LiveSessionPiiVaultScreen(
              onBackToWorkspace: () => _go(StudioRoute.mainWorkspace),
              onOpenAuditLog: () => _go(StudioRoute.auditLogExport),
              onOpenPolicyGate: () => _go(StudioRoute.policyGateEditor),
            ),
          StudioRoute.auditLogExport => AuditLogExportScreen(
              onBackToWorkspace: () => _go(StudioRoute.mainWorkspace),
              onOpenPiiVault: () => _go(StudioRoute.liveSessionPiiVault),
              onOpenPolicyGate: () => _go(StudioRoute.policyGateEditor),
            ),
          StudioRoute.policyGateEditor => PolicyGateRulesEditorScreen(
              onBackToWorkspace: () => _go(StudioRoute.mainWorkspace),
              onOpenAuditLog: () => _go(StudioRoute.auditLogExport),
            ),
          StudioRoute.acpAgentsManager => AcpAgentsManagerScreen(
              onNavigate: _go,
            ),
          StudioRoute.mcpServersRegistry => McpServersRegistryScreen(
              onNavigate: _go,
            ),
          StudioRoute.skillsPlugins => SkillsPluginsScreen(
              onNavigate: _go,
            ),
          StudioRoute.inferenceStorageSync => InferenceStorageSyncScreen(
              onNavigate: _go,
            ),
          StudioRoute.motionPreview => MotionPreviewScreen(
              onNavigate: _go,
            ),
          StudioRoute.setupWizard ||
          StudioRoute.vaultUnlock ||
          StudioRoute.workspaceSwitcher ||
          StudioRoute.mobilePreview =>
            const SizedBox.shrink(),
        };

        return StudioDesktopShell(
          activeRoute: _route,
          onNavigate: _go,
          child: page,
        );
      },
    );
  }
}
