#![cfg_attr(test, allow(clippy::unwrap_used, clippy::expect_used, clippy::panic))]

//! `rago-daemon` — RAGO Studio Local & Remote Control Plane.
//!
//! Bridges the unified Flutter Desktop & Mobile app (`apps/rago-app`) with:
//! - Native `rago-sdk` Agents, Teams & Knowledge Engine over AG-UI 1.0 SSE
//! - External CLI Agents over bidirectional ACP (`agy acp`, `claude-agent-acp`, `pi-acp`, ...)
//! - Cross-device HITL Approvals & Unified Diff Review (`PendingApprovalHub`)
//! - Zero-Trust PII MaskVault & Air-Gap Classification PolicyGate

pub mod acp;
pub mod approvals;
pub mod diff;
pub mod governance_service;
pub mod knowledge_service;
pub mod persistence;
pub mod pii_store;
pub mod routes;
pub mod skills_service;
pub mod state;

pub use acp::{
    AcpAgentConfig, AcpBridgeClient, AcpClientHost, AcpHandshakeResult, AcpMemberAdapter,
    AcpProcessManager, AcpRunOverrides, AcpRuntimeOptions, AcpScanEntry, PermissionMode,
    StudioAcpHost,
};
pub use approvals::{
    ApprovalActionKind, ApprovalRiskLevel, ApprovalStreamEvent, PendingApprovalHub,
    PendingApprovalItem, StudioApprovalDecision,
};
pub use diff::{DiffStats, UnifiedDiffPreview, compute_unified_diff};
pub use governance_service::{
    AuditLogEntry, AuditVerifyReport, GovernanceStudioService, InfraConfigState, McpServerEntry,
    McpToolSpec, PolicyGateConfig, PolicyTestResult, SlashTemplateItem, TemplateVariable,
    VaultStatus, VnPiiRuleConfig, WorkspaceItem,
};
pub use knowledge_service::{
    DocumentInspectionView, IngestionJob, IngestionStage, InspectedChunk, KnowledgeStudioService,
    NotebookDlpPolicy, NotebookRecord, NotebookSourceRecord, TocNodeView,
};
pub use pii_store::{PiiTokenSummary, SessionPiiRegistry};
pub use routes::build_router;
pub use skills_service::{PluginEntry, SkillEntry, SkillsPluginsService};
pub use state::{
    DaemonBootstrapInfo, KillSwitchReport, OperatingMode, StudioDaemonState, StudioNotebookSummary,
    StudioSessionSummary, StudioTargetResolver, StudioWorkspace, parse_classification_str,
};
