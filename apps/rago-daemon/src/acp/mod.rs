//! First-class Agent Client Protocol (ACP) integration layer for RAGO Studio.
//!
//! Supports supervising real external CLI coding/task agents (`agy acp`, `claude-agent-acp`,
//! `pi-acp`, `codex-acp`, `gemini`, or any JSON-RPC 2.0 stdio ACP agent) with:
//! - Full bidirectional RPC (`fs/read_text_file`, `fs/write_text_file`, `terminal/*`,
//!   `session/request_permission` spec-compliant `options`/`optionId` + legacy fallback)
//! - `SessionUpdate::Plan`, `AvailableCommandsUpdate`, `CurrentModeUpdate`, thinking & tool streams
//! - Bounded `stderr` capture for Diagnostics & Test Handshake (`17-acp-agents-manager`)
//! - Dedicated process-group isolation + `killpg` for Remote Kill Switch (`24-mobile-connection-lock`)
//! - Zero-Trust PII boundary (`MaskVault`) & Air-Gap classification enforcement (`PolicyGate`)

pub mod bridge;
pub mod manager;
pub mod member_adapter;
pub mod protocol;

pub use bridge::{AcpBridgeClient, AcpClientHost, AcpHostPermissionDecision, AcpSessionEvent};
pub use manager::{
    AcpAgentConfig, AcpHandshakeResult, AcpProcessManager, AcpRuntimeOptions, AcpScanEntry,
    default_acp_presets,
};
pub use member_adapter::{AcpMemberAdapter, AcpRunOverrides, PermissionMode, StudioAcpHost};
pub use protocol::{
    ACP_PROTOCOL_VERSION, AcpAvailableCommand, AcpClientCapabilities, AcpContentBlock,
    AcpFsCapabilities, AcpInitializeParams, AcpInitializeResult, AcpMcpServerSpec,
    AcpPermissionOption, AcpPlanEntry, AcpRequestPermissionParams, AcpSessionNewParams,
    AcpSessionNewResult, AcpSessionPromptParams, AcpSessionPromptResult, AcpSessionSetModeParams,
    AcpSessionUpdate, AcpSessionUpdateParams, FsReadTextFileParams, FsReadTextFileResult,
    FsWriteTextFileParams, FsWriteTextFileResult, TerminalCreateParams, TerminalCreateResult,
    TerminalExitStatus, TerminalOutputParams, TerminalOutputResult, TerminalRefParams,
};
