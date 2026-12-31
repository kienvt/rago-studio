//! Zero-Trust `AcpMemberAdapter` implementing `rago::Member` + `StudioAcpHost`
//! implementing `AcpClientHost` with:
//! - Hard Air-Gap Lock (`DataClassification >= Level3Confidential` blocks unverified cloud ACP)
//! - Two-way PII masking (`SessionPiiRegistry` backed by `MaskVault` + `VnPiiDetectorPlugin`)
//! - `WorkspaceJail` + Unified Diff preview + `PendingApprovalHub` for `fs/write_text_file`
//! - `default_os_sandbox()` + `PendingApprovalHub` for `terminal/create`
//! - Cooperative `session/request_permission` routed to Desktop Modal & Mobile Approvals Queue

use std::collections::{BTreeMap, HashMap};
use std::path::PathBuf;
use std::sync::Arc;
use std::time::Duration;

use async_trait::async_trait;
use chrono::Utc;
use futures::stream::{BoxStream, StreamExt};
use rago::{
    DataClassification, Member, RagoError, RunContext, RunEvent, RunInput, RunOutput,
    SandboxBackend, SandboxExecSpec, ToolCapability, WorkspaceJail, default_os_sandbox,
};
use tokio::sync::{Mutex, mpsc};
use tokio_util::sync::CancellationToken;
use uuid::Uuid;

use crate::acp::bridge::{
    AcpBridgeClient, AcpClientHost, AcpHostPermissionDecision, AcpSessionEvent,
};
use crate::acp::manager::{AcpAgentConfig, AcpProcessManager};
use crate::acp::protocol::{
    AcpClientCapabilities, AcpContentBlock, AcpFsCapabilities, AcpMcpServerSpec,
    AcpRequestPermissionParams, FsReadTextFileParams, FsWriteTextFileParams, TerminalCreateParams,
    TerminalExitStatus, TerminalOutputParams, TerminalOutputResult, TerminalRefParams,
};
use crate::approvals::{
    ApprovalActionKind, ApprovalOptionItem, ApprovalRiskLevel, PendingApprovalHub,
    PendingApprovalItem, StudioApprovalDecision,
};
use crate::diff::compute_unified_diff;
use crate::governance_service::GovernanceStudioService;
use crate::pii_store::SessionPiiRegistry;

const DEFAULT_APPROVAL_TIMEOUT: Duration = Duration::from_secs(300);

/// Execution permission profile governing HITL vs. automated execution inside `WorkspaceJail`.
/// Even in `Auto` mode, hard `PolicyGate` denylists (`.env`, `*.pem`, `rm -rf /`, Air-Gap `MẬT`)
/// and `WorkspaceJail` confinement ALWAYS remain strictly enforced.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default, serde::Serialize, serde::Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum PermissionMode {
    /// Ask human approval (HITL) before edits, commands, and external ACP permission requests.
    #[default]
    Default,
    /// Strictly read-only: blocks all file writes and shell commands; passes `plan` mode to ACP.
    Plan,
    /// Auto-approve file writes inside `WorkspaceJail`; still ask HITL for shell commands.
    AcceptEdits,
    /// Auto-approve workspace edits, safe shell commands, and ACP permissions without blocking HITL.
    Auto,
}

impl PermissionMode {
    pub fn from_str_lossy(raw: &str) -> Self {
        match raw.trim().to_lowercase().as_str() {
            "plan" | "read_only" | "readonly" => Self::Plan,
            "accept_edits" | "accept-edits" | "edits" => Self::AcceptEdits,
            "auto" | "yolo" | "bypass" | "autonomous" => Self::Auto,
            _ => Self::Default,
        }
    }

    pub fn as_acp_mode_id(self) -> &'static str {
        match self {
            Self::Default => "default",
            Self::Plan => "plan",
            Self::AcceptEdits => "accept-edits",
            Self::Auto => "auto",
        }
    }
}

/// Optional per-run overrides forwarded from `POST /v1/ag-ui` (`forwardedProps`).
#[derive(Debug, Clone, Default)]
pub struct AcpRunOverrides {
    pub permission_mode: PermissionMode,
    pub model_id: Option<String>,
    pub thought_level: Option<String>,
    pub extra_instructions: Option<String>,
}

struct TerminalRecord {
    output: String,
    truncated: bool,
    exit_code: Option<i32>,
}

/// Concrete Zero-Trust `AcpClientHost` enforcing `WorkspaceJail`, Unified Diff preview,
/// OS Sandbox execution, and cross-device HITL approvals via `PendingApprovalHub`.
pub struct StudioAcpHost {
    agent_id: String,
    session_id: String,
    jail: WorkspaceJail,
    sandbox: Arc<dyn SandboxBackend>,
    approvals: PendingApprovalHub,
    approval_timeout: Duration,
    permission_mode: PermissionMode,
    governance: Option<GovernanceStudioService>,
    terminals: Arc<Mutex<HashMap<String, TerminalRecord>>>,
}

impl StudioAcpHost {
    pub fn new(
        agent_id: impl Into<String>,
        session_id: impl Into<String>,
        workspace_root: PathBuf,
        approvals: PendingApprovalHub,
    ) -> Result<Self, RagoError> {
        let jail = WorkspaceJail::new(&workspace_root)?;
        Ok(Self {
            agent_id: agent_id.into(),
            session_id: session_id.into(),
            jail,
            sandbox: default_os_sandbox(),
            approvals,
            approval_timeout: DEFAULT_APPROVAL_TIMEOUT,
            permission_mode: PermissionMode::Default,
            governance: None,
            terminals: Arc::new(Mutex::new(HashMap::new())),
        })
    }

    pub fn with_approval_timeout(mut self, timeout: Duration) -> Self {
        self.approval_timeout = timeout;
        self
    }

    pub fn with_permission_mode(mut self, mode: PermissionMode) -> Self {
        self.permission_mode = mode;
        self
    }

    pub fn with_governance(mut self, governance: GovernanceStudioService) -> Self {
        self.governance = Some(governance);
        self
    }
}

#[async_trait]
impl AcpClientHost for StudioAcpHost {
    async fn request_permission(
        &self,
        req: &AcpRequestPermissionParams,
    ) -> AcpHostPermissionDecision {
        let tool_name = req.resolved_tool_name();
        let summary = req.resolved_summary();
        let tool_call_id = req.resolved_tool_call_id();
        let options: Vec<ApprovalOptionItem> = req
            .options
            .iter()
            .map(|o| ApprovalOptionItem {
                option_id: o.option_id.clone(),
                label: o.name.clone(),
                kind: o.kind.clone(),
            })
            .collect();

        let command_preview = req
            .tool_call
            .as_ref()
            .and_then(|tc| tc.get("rawInput"))
            .map(|v| v.to_string())
            .or_else(|| (!req.arguments.is_null()).then(|| req.arguments.to_string()));

        // Hard PolicyGate check BEFORE any auto-approval!
        if let Some(ref gov) = self.governance {
            let inspect_str = command_preview.as_deref().unwrap_or(&tool_name);
            let verdict = gov.simulate_policy_check("shell", inspect_str).await;
            if verdict.verdict == "DENY" {
                gov.append_audit(
                    &format!("acp:{}", self.agent_id),
                    "policy_block",
                    &tool_name,
                    "Bị chặn",
                    &verdict.explanation,
                )
                .await;
                return AcpHostPermissionDecision::Cancelled;
            }
        }

        // PermissionMode::Plan blocks write/exec permissions fail-closed.
        if self.permission_mode == PermissionMode::Plan {
            return AcpHostPermissionDecision::Cancelled;
        }

        // PermissionMode::Auto approves safe workspace permissions without HITL wait,
        // while still recording an immutable BLAKE3 audit log entry.
        if self.permission_mode == PermissionMode::Auto {
            if let Some(ref gov) = self.governance {
                gov.append_audit(
                    &format!("acp:{}", self.agent_id),
                    "auto_approve",
                    &tool_name,
                    "Thành công",
                    "Chế độ Tự động (Auto) đã duyệt thao tác trong phạm vi WorkspaceJail",
                )
                .await;
            }
            let option_id = pick_option_id(&options, "allow_once")
                .or_else(|| pick_option_id(&options, "allow_always"))
                .or_else(|| options.first().map(|o| o.option_id.clone()))
                .unwrap_or_else(|| "allow_once".to_string());
            return AcpHostPermissionDecision::Selected {
                option_id,
                legacy_outcome: "allow_once".to_string(),
            };
        }

        let item = PendingApprovalItem {
            id: format!("apr_{}", Uuid::new_v4().simple()),
            session_id: self.session_id.clone(),
            agent_id: self.agent_id.clone(),
            tool_call_id,
            action_kind: ApprovalActionKind::AcpPermission,
            tool_name: tool_name.clone(),
            title: format!("ACP Agent yêu cầu quyền: {tool_name}"),
            summary,
            policy_notice: "PolicyGate: Thao tác từ External ACP Agent cần phê duyệt HITL"
                .to_string(),
            risk_level: ApprovalRiskLevel::Medium,
            command_preview,
            diff_preview: None,
            options: options.clone(),
            created_at: Utc::now(),
        };

        let action_key = format!("acp:{}:*", self.agent_id);
        let res = self
            .approvals
            .request_and_wait(item, &action_key, self.approval_timeout)
            .await;

        match res.decision {
            StudioApprovalDecision::AllowOnce => {
                let option_id = res
                    .selected_option_id
                    .or_else(|| pick_option_id(&options, "allow_once"))
                    .or_else(|| pick_option_id(&options, "allow_always"))
                    .or_else(|| {
                        options
                            .iter()
                            .find(|o| !o.kind.to_lowercase().contains("reject"))
                            .map(|o| o.option_id.clone())
                    })
                    .unwrap_or_else(|| "allow_once".to_string());
                AcpHostPermissionDecision::Selected {
                    option_id,
                    legacy_outcome: "allow_once".to_string(),
                }
            }
            StudioApprovalDecision::AllowSession => {
                // Agents like `agy acp` only advertise `allow_once` (`optionId: "allow"`)
                // and `reject_once` (`optionId: "deny"`), so fall back to `allow_once`
                // while `PendingApprovalHub` caches the session-wide allow locally!
                let option_id = res
                    .selected_option_id
                    .or_else(|| pick_option_id(&options, "allow_always"))
                    .or_else(|| pick_option_id(&options, "allow_once"))
                    .or_else(|| {
                        options
                            .iter()
                            .find(|o| !o.kind.to_lowercase().contains("reject"))
                            .map(|o| o.option_id.clone())
                    })
                    .unwrap_or_else(|| "allow_once".to_string());
                AcpHostPermissionDecision::Selected {
                    option_id,
                    legacy_outcome: "allow_always".to_string(),
                }
            }
            StudioApprovalDecision::Deny => {
                if let Some(reject_id) = pick_option_id(&options, "reject_once")
                    .or_else(|| pick_option_id(&options, "reject_always"))
                {
                    AcpHostPermissionDecision::Selected {
                        option_id: reject_id,
                        legacy_outcome: "reject_once".to_string(),
                    }
                } else {
                    AcpHostPermissionDecision::Cancelled
                }
            }
        }
    }

    async fn read_text_file(&self, req: &FsReadTextFileParams) -> Result<String, RagoError> {
        let resolved = self.jail.resolve_existing(&req.path)?;
        let content =
            tokio::fs::read_to_string(&resolved)
                .await
                .map_err(|e| RagoError::ToolExecution {
                    tool: "fs/read_text_file".to_string(),
                    reason: format!("không đọc được '{}': {e}", req.path),
                })?;

        if let (Some(start_line), Some(limit)) = (req.line, req.limit) {
            let start_idx = start_line.saturating_sub(1) as usize;
            let sliced: Vec<&str> = content
                .lines()
                .skip(start_idx)
                .take(limit as usize)
                .collect();
            return Ok(sliced.join("\n"));
        }
        Ok(content)
    }

    async fn write_text_file(&self, req: &FsWriteTextFileParams) -> Result<(), RagoError> {
        if self.permission_mode == PermissionMode::Plan {
            return Err(RagoError::PolicyDenied(
                "Chế độ Chỉ đọc (Plan) đang bật: không cho phép ghi tệp".to_string(),
            ));
        }

        // 0. Hard PolicyGate glob blocklist check (cannot be bypassed even in Auto/AcceptEdits).
        if let Some(ref gov) = self.governance {
            let verdict = gov.simulate_policy_check("write", &req.path).await;
            if verdict.verdict == "DENY" {
                return Err(RagoError::PolicyDenied(verdict.explanation));
            }
        }

        // 1. Strict WorkspaceJail canonicalization & symlink escape check.
        let resolved = self.jail.resolve_for_write(&req.path)?;

        // 2. Compute Unified Diff preview BEFORE touching disk.
        let old_text = tokio::fs::read_to_string(&resolved).await.ok();
        let diff = compute_unified_diff(&req.path, old_text.as_deref(), &req.content, 3);

        // 3. Auto-approve in AcceptEdits / Auto modes (logged to BLAKE3 audit); else require HITL.
        if matches!(
            self.permission_mode,
            PermissionMode::AcceptEdits | PermissionMode::Auto
        ) {
            if let Some(ref gov) = self.governance {
                gov.append_audit(
                    &format!("acp:{}", self.agent_id),
                    "auto_write_file",
                    &req.path,
                    "Thành công",
                    &format!(
                        "Tự duyệt ghi tệp (+{}/-{} dòng) theo chế độ {:?}",
                        diff.stats.added_lines, diff.stats.removed_lines, self.permission_mode
                    ),
                )
                .await;
            }
        } else {
            let item = PendingApprovalItem {
                id: format!("apr_{}", Uuid::new_v4().simple()),
                session_id: self.session_id.clone(),
                agent_id: self.agent_id.clone(),
                tool_call_id: format!("write_{}", Uuid::new_v4().simple()),
                action_kind: ApprovalActionKind::WriteFile,
                tool_name: "fs/write_text_file".to_string(),
                title: format!("Đối chiếu thay đổi tệp: {}", req.path),
                summary: format!(
                    "+{} / -{} dòng ({} hunks)",
                    diff.stats.added_lines, diff.stats.removed_lines, diff.stats.total_hunks
                ),
                policy_notice: "PolicyGate: Kiểm duyệt Unified Diff trước khi ghi xuống đĩa cục bộ"
                    .to_string(),
                risk_level: ApprovalRiskLevel::Medium,
                command_preview: None,
                diff_preview: Some(diff),
                options: vec![
                    ApprovalOptionItem {
                        option_id: "allow_once".to_string(),
                        label: "Chấp nhận thay đổi".to_string(),
                        kind: "allow_once".to_string(),
                    },
                    ApprovalOptionItem {
                        option_id: "reject_once".to_string(),
                        label: "Từ chối".to_string(),
                        kind: "reject_once".to_string(),
                    },
                ],
                created_at: Utc::now(),
            };

            let action_key = format!("acp:{}:fs/write_text_file:{}", self.agent_id, req.path);
            let res = self
                .approvals
                .request_and_wait(item, &action_key, self.approval_timeout)
                .await;

            if res.decision == StudioApprovalDecision::Deny {
                return Err(RagoError::PolicyDenied(format!(
                    "Người dùng đã từ chối ghi tệp '{}'",
                    req.path
                )));
            }
        }

        if let Some(parent) = resolved.parent() {
            tokio::fs::create_dir_all(parent)
                .await
                .map_err(|e| RagoError::ToolExecution {
                    tool: "fs/write_text_file".to_string(),
                    reason: format!("không tạo được thư mục cha: {e}"),
                })?;
        }
        tokio::fs::write(&resolved, &req.content)
            .await
            .map_err(|e| RagoError::ToolExecution {
                tool: "fs/write_text_file".to_string(),
                reason: format!("không ghi được tệp '{}': {e}", req.path),
            })?;
        Ok(())
    }

    async fn terminal_create(&self, req: &TerminalCreateParams) -> Result<String, RagoError> {
        if self.permission_mode == PermissionMode::Plan {
            return Err(RagoError::PolicyDenied(
                "Chế độ Chỉ đọc (Plan) đang bật: không cho phép chạy lệnh Shell".to_string(),
            ));
        }

        let full_cmd = if req.args.is_empty() {
            req.command.clone()
        } else {
            format!("{} {}", req.command, req.args.join(" "))
        };

        // Hard PolicyGate shell denylist check (never bypassed, even in Auto mode!).
        if let Some(ref gov) = self.governance {
            let verdict = gov.simulate_policy_check("shell", &full_cmd).await;
            if verdict.verdict == "DENY" {
                return Err(RagoError::PolicyDenied(verdict.explanation));
            }
        }

        if self.permission_mode == PermissionMode::Auto {
            if let Some(ref gov) = self.governance {
                gov.append_audit(
                    &format!("acp:{}", self.agent_id),
                    "auto_exec_shell",
                    &full_cmd,
                    "Thành công",
                    "Chế độ Tự động (Auto) chạy lệnh trong OS Sandbox & WorkspaceJail",
                )
                .await;
            }
        } else {
            let item = PendingApprovalItem {
                id: format!("apr_{}", Uuid::new_v4().simple()),
                session_id: self.session_id.clone(),
                agent_id: self.agent_id.clone(),
                tool_call_id: format!("term_{}", Uuid::new_v4().simple()),
                action_kind: ApprovalActionKind::ExecTerminal,
                tool_name: "terminal/create".to_string(),
                title: "Agent yêu cầu thực thi lệnh Shell".to_string(),
                summary: format!("Chạy trong OS Sandbox tại workspace: {full_cmd}"),
                policy_notice:
                    "PolicyGate: Thực thi lệnh hệ thống qua OS Sandbox (env đã lọc sạch)"
                        .to_string(),
                risk_level: ApprovalRiskLevel::High,
                command_preview: Some(full_cmd.clone()),
                diff_preview: None,
                options: vec![
                    ApprovalOptionItem {
                        option_id: "allow_once".to_string(),
                        label: "Cho phép một lần".to_string(),
                        kind: "allow_once".to_string(),
                    },
                    ApprovalOptionItem {
                        option_id: "allow_always".to_string(),
                        label: "Luôn cho phép trong phiên".to_string(),
                        kind: "allow_always".to_string(),
                    },
                    ApprovalOptionItem {
                        option_id: "reject_once".to_string(),
                        label: "Từ chối".to_string(),
                        kind: "reject_once".to_string(),
                    },
                ],
                created_at: Utc::now(),
            };

            let action_key = format!("acp:{}:terminal/create:{}", self.agent_id, req.command);
            let res = self
                .approvals
                .request_and_wait(item, &action_key, self.approval_timeout)
                .await;

            if res.decision == StudioApprovalDecision::Deny {
                return Err(RagoError::PolicyDenied(format!(
                    "Người dùng đã từ chối chạy lệnh '{full_cmd}'"
                )));
            }
        }

        let cwd = match &req.cwd {
            Some(c) if !c.is_empty() => self.jail.resolve_existing(c)?,
            _ => self.jail.root().to_path_buf(),
        };

        let spec = SandboxExecSpec {
            command: full_cmd,
            cwd,
            workspace_root: self.jail.root().to_path_buf(),
            extra_env: BTreeMap::new(),
            network_allowed: false,
            timeout: Duration::from_secs(60),
            use_pty: false,
        };
        let out = self.sandbox.exec(spec, CancellationToken::new()).await?;
        let combined = if out.stderr.is_empty() {
            out.stdout
        } else if out.stdout.is_empty() {
            out.stderr
        } else {
            format!("{}\n{}", out.stdout, out.stderr)
        };

        let terminal_id = format!("term_{}", Uuid::new_v4().simple());
        self.terminals.lock().await.insert(
            terminal_id.clone(),
            TerminalRecord {
                output: combined,
                truncated: out.timed_out,
                exit_code: Some(out.exit_code),
            },
        );
        Ok(terminal_id)
    }

    async fn terminal_output(
        &self,
        req: &TerminalOutputParams,
    ) -> Result<TerminalOutputResult, RagoError> {
        let guard = self.terminals.lock().await;
        let rec = guard
            .get(&req.terminal_id)
            .ok_or_else(|| RagoError::ToolExecution {
                tool: "terminal/output".to_string(),
                reason: format!("unknown terminal_id '{}'", req.terminal_id),
            })?;
        Ok(TerminalOutputResult {
            output: rec.output.clone(),
            truncated: rec.truncated,
            exit_status: Some(TerminalExitStatus {
                exit_code: rec.exit_code,
                signal: None,
            }),
        })
    }

    async fn terminal_wait_for_exit(
        &self,
        req: &TerminalRefParams,
    ) -> Result<TerminalExitStatus, RagoError> {
        let guard = self.terminals.lock().await;
        let rec = guard
            .get(&req.terminal_id)
            .ok_or_else(|| RagoError::ToolExecution {
                tool: "terminal/wait_for_exit".to_string(),
                reason: format!("unknown terminal_id '{}'", req.terminal_id),
            })?;
        Ok(TerminalExitStatus {
            exit_code: rec.exit_code,
            signal: None,
        })
    }

    async fn terminal_kill(&self, _req: &TerminalRefParams) -> Result<(), RagoError> {
        Ok(())
    }

    async fn terminal_release(&self, req: &TerminalRefParams) -> Result<(), RagoError> {
        self.terminals.lock().await.remove(&req.terminal_id);
        Ok(())
    }
}

fn pick_option_id(options: &[ApprovalOptionItem], target_kind: &str) -> Option<String> {
    options
        .iter()
        .find(|o| o.kind.eq_ignore_ascii_case(target_kind))
        .map(|o| o.option_id.clone())
}

/// Wraps an external ACP agent configuration as a first-class `rago::Member` so it plugs
/// directly into `rago::AgUiAdapter` (`POST /v1/ag-ui`) alongside native Rago Agents & Teams.
pub struct AcpMemberAdapter {
    config: AcpAgentConfig,
    workspace_root: PathBuf,
    mcp_servers: Vec<AcpMcpServerSpec>,
    process_manager: AcpProcessManager,
    approvals: PendingApprovalHub,
    pii: SessionPiiRegistry,
    overrides: AcpRunOverrides,
    governance: Option<GovernanceStudioService>,
    capabilities: Vec<ToolCapability>,
}

impl AcpMemberAdapter {
    pub fn new(
        config: AcpAgentConfig,
        workspace_root: PathBuf,
        mcp_servers: Vec<AcpMcpServerSpec>,
        process_manager: AcpProcessManager,
        approvals: PendingApprovalHub,
        pii: SessionPiiRegistry,
    ) -> Self {
        Self {
            config,
            workspace_root,
            mcp_servers,
            process_manager,
            approvals,
            pii,
            overrides: AcpRunOverrides::default(),
            governance: None,
            capabilities: vec![
                ToolCapability::ReadFs,
                ToolCapability::WriteFs,
                ToolCapability::ExecShell,
            ],
        }
    }

    pub fn with_overrides(mut self, overrides: AcpRunOverrides) -> Self {
        self.overrides = overrides;
        self
    }

    pub fn with_governance(mut self, governance: GovernanceStudioService) -> Self {
        self.governance = Some(governance);
        self
    }

    /// Hard Air-Gap invariant: Level 3+ (`Level3Confidential`, `Level4Secret`, `Level5TopSecret`)
    /// MUST NEVER route to unverified external cloud ACP agents.
    pub fn verify_classification_allowed(
        &self,
        classification: DataClassification,
    ) -> Result<(), RagoError> {
        if classification >= DataClassification::Level3Confidential && !self.config.on_prem_verified
        {
            return Err(RagoError::PolicyDenied(format!(
                "Air-Gap PolicyGate: Dữ liệu cấp '{}' bị khóa cứng nội bộ — không được phép gửi tới external cloud ACP agent '{}'. Vui lòng chuyển sang On-Prem LLM.",
                u8::from(classification),
                self.config.display_name
            )));
        }
        Ok(())
    }
}

#[async_trait]
impl Member for AcpMemberAdapter {
    fn id(&self) -> &str {
        &self.config.id
    }

    fn name(&self) -> &str {
        &self.config.display_name
    }

    fn capabilities(&self) -> &[ToolCapability] {
        &self.capabilities
    }

    async fn run(&self, ctx: RunContext, input: RunInput) -> Result<RunOutput, RagoError> {
        let mut stream = self.run_stream(ctx, input).await?;
        let mut output_text = String::new();
        let mut final_output: Option<RunOutput> = None;
        while let Some(item) = stream.next().await {
            match item? {
                RunEvent::TextDelta { text } => output_text.push_str(&text),
                RunEvent::RunCompleted { output } => final_output = Some(output),
                _ => {}
            }
        }
        Ok(final_output.unwrap_or_else(|| RunOutput {
            run_id: Uuid::new_v4().to_string(),
            text: output_text,
            usage: Default::default(),
            turns: 1,
            messages: Vec::new(),
            metadata: BTreeMap::new(),
        }))
    }

    async fn run_stream(
        &self,
        ctx: RunContext,
        input: RunInput,
    ) -> Result<BoxStream<'static, Result<RunEvent, RagoError>>, RagoError> {
        self.verify_classification_allowed(ctx.data_classification)?;

        let config = self.config.clone();
        let workspace_root = self.workspace_root.clone();
        let mcp_servers = self.mcp_servers.clone();
        let process_manager = self.process_manager.clone();
        let approvals = self.approvals.clone();
        let pii = self.pii.clone();
        let overrides = self.overrides.clone();
        let governance = self.governance.clone();

        let run_id = ctx.run_id.clone();
        let session_id = ctx.session_id.clone();
        let prompt_text = input.message.clone();

        let (tx, rx) = mpsc::channel::<Result<RunEvent, RagoError>>(256);

        tokio::spawn(async move {
            let _ = tx
                .send(Ok(RunEvent::RunStarted {
                    run_id: run_id.clone(),
                    session_id: session_id.clone(),
                    agent_id: config.id.clone(),
                }))
                .await;

            // 1. Mask raw PII BEFORE it ever leaves the local Rust PolicyGate boundary.
            let (masked_core, _newly_masked) =
                pii.mask_for_session(&session_id, &prompt_text).await;
            let masked_prompt = match overrides.extra_instructions.as_deref() {
                Some(extra) if !extra.trim().is_empty() => format!("{extra}\n\n{masked_core}"),
                _ => masked_core,
            };

            // 2. Build Zero-Trust ACP Host (with PermissionMode & PolicyGate) + spawn isolated subprocess.
            let host = match StudioAcpHost::new(
                config.id.clone(),
                session_id.clone(),
                workspace_root.clone(),
                approvals,
            ) {
                Ok(mut h) => {
                    h = h.with_permission_mode(overrides.permission_mode);
                    if let Some(gov) = governance {
                        h = h.with_governance(gov);
                    }
                    Arc::new(h)
                }
                Err(e) => {
                    let _ = tx.send(Err(e)).await;
                    return;
                }
            };

            let cwd_str = workspace_root.display().to_string();
            let client = match AcpBridgeClient::spawn_process(
                &config.command,
                &config.args,
                &config.env_allowlist,
                Some(&cwd_str),
                host,
            ) {
                Ok(c) => Arc::new(c),
                Err(e) => {
                    let _ = tx.send(Err(e)).await;
                    return;
                }
            };

            let active_key = format!("{session_id}:{}", config.id);
            process_manager
                .register_active(active_key.clone(), Arc::clone(&client))
                .await;

            let init_res = client
                .initialize(AcpClientCapabilities {
                    fs: AcpFsCapabilities {
                        read_text_file: true,
                        write_text_file: true,
                    },
                    terminal: true,
                })
                .await;
            if let Err(e) = init_res {
                client.terminate().await;
                process_manager.unregister_active(&active_key).await;
                let _ = tx.send(Err(e)).await;
                return;
            }

            let session_res = client.session_new(&cwd_str, mcp_servers).await;
            let acp_session_id = match session_res {
                Ok(s) => s.session_id,
                Err(e) => {
                    client.terminate().await;
                    process_manager.unregister_active(&active_key).await;
                    let _ = tx.send(Err(e)).await;
                    return;
                }
            };

            // 3. Apply dynamic ACP Mode, Model & Thinking Level if selected (best-effort for peers that support them).
            let mode_id = overrides.permission_mode.as_acp_mode_id();
            if overrides.permission_mode != PermissionMode::Default {
                let _ = client.session_set_mode(&acp_session_id, mode_id).await;
            }
            if let Some(ref model_id) = overrides.model_id
                && !model_id.trim().is_empty()
            {
                let _ = client
                    .session_set_config_option(&acp_session_id, "model", model_id.trim())
                    .await;
            }
            if let Some(ref thought) = overrides.thought_level
                && !thought.trim().is_empty()
            {
                let _ = client
                    .session_set_config_option(&acp_session_id, "thought_level", thought.trim())
                    .await;
            }

            let mut sub_rx = client.subscribe_session(&acp_session_id).await;
            let tx_forward = tx.clone();
            let pii_forward = pii.clone();
            let sid_forward = session_id.clone();

            let forward_handle = tokio::spawn(async move {
                let mut collected = String::new();
                while let Some(evt) = sub_rx.recv().await {
                    match evt {
                        AcpSessionEvent::Run(RunEvent::TextDelta { text }) => {
                            let local_text =
                                pii_forward.unmask_for_session(&sid_forward, &text).await;
                            collected.push_str(&local_text);
                            let _ = tx_forward
                                .send(Ok(RunEvent::TextDelta { text: local_text }))
                                .await;
                        }
                        AcpSessionEvent::Run(other) => {
                            let _ = tx_forward.send(Ok(other)).await;
                        }
                        AcpSessionEvent::Plan { entries } => {
                            let summary = entries
                                .iter()
                                .map(|e| format!("[{}] {}", e.status, e.content))
                                .collect::<Vec<_>>()
                                .join("\n");
                            let _ = tx_forward
                                .send(Ok(RunEvent::ThinkingDelta {
                                    text: format!("Kế hoạch ACP:\n{summary}\n"),
                                }))
                                .await;
                        }
                        AcpSessionEvent::AvailableCommands { .. }
                        | AcpSessionEvent::CurrentMode { .. } => {}
                    }
                }
                collected
            });

            let prompt_res = client
                .session_prompt(
                    &acp_session_id,
                    vec![AcpContentBlock::Text {
                        text: masked_prompt,
                    }],
                )
                .await;

            client.unsubscribe_session(&acp_session_id).await;
            client.terminate().await;
            process_manager.unregister_active(&active_key).await;

            let full_text = forward_handle.await.unwrap_or_default();
            match prompt_res {
                Ok(_) => {
                    let _ = tx
                        .send(Ok(RunEvent::RunCompleted {
                            output: RunOutput {
                                run_id,
                                text: full_text,
                                usage: Default::default(),
                                turns: 1,
                                messages: Vec::new(),
                                metadata: BTreeMap::new(),
                            },
                        }))
                        .await;
                }
                Err(e) => {
                    let _ = tx.send(Err(e)).await;
                }
            }
        });

        let stream = futures::stream::unfold(rx, |mut rx| async {
            rx.recv().await.map(|item| (item, rx))
        })
        .boxed();
        Ok(stream)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::acp::protocol::AcpPermissionOption;

    #[tokio::test]
    async fn allow_session_falls_back_to_allow_once_option_id_for_agy_and_caches_session() {
        let tmp = tempfile::tempdir().unwrap();
        let approvals = PendingApprovalHub::new();
        let host = StudioAcpHost::new(
            "agy",
            "sess_test_1",
            tmp.path().to_path_buf(),
            approvals.clone(),
        )
        .unwrap()
        .with_approval_timeout(Duration::from_secs(5));

        let agy_options = vec![
            AcpPermissionOption {
                option_id: "allow".to_string(),
                name: "Allow".to_string(),
                kind: "allow_once".to_string(),
            },
            AcpPermissionOption {
                option_id: "deny".to_string(),
                name: "Deny".to_string(),
                kind: "reject_once".to_string(),
            },
        ];

        let req1 = AcpRequestPermissionParams {
            session_id: "s1".to_string(),
            tool_call: None,
            options: agy_options.clone(),
            tool_call_id: Some("call_1".to_string()),
            tool_name: Some("find . -maxdepth 2".to_string()),
            summary: Some("List dirs".to_string()),
            arguments: serde_json::Value::Null,
        };

        // Approve #1 with AllowSession (simulating clicking "Luôn cho phép trong phiên")
        let approvals_bg = approvals.clone();
        tokio::spawn(async move {
            loop {
                let pending = approvals_bg.list_pending().await;
                if let Some(first) = pending.first() {
                    approvals_bg
                        .decide(
                            &first.id,
                            StudioApprovalDecision::AllowSession,
                            None,
                            None,
                            "desktop",
                        )
                        .await;
                    break;
                }
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
        });

        let dec1 = host.request_permission(&req1).await;
        match dec1 {
            AcpHostPermissionDecision::Selected { option_id, .. } => {
                assert_eq!(option_id, "allow");
            }
            other => panic!("expected Selected(allow), got {other:?}"),
        }

        // Request #2 with a DIFFERENT command in the SAME session must auto-approve
        // immediately without blocking, still returning valid optionId `"allow"`!
        let req2 = AcpRequestPermissionParams {
            session_id: "s1".to_string(),
            tool_call: None,
            options: agy_options,
            tool_call_id: Some("call_2".to_string()),
            tool_name: Some("ls -la apps/".to_string()),
            summary: Some("List apps".to_string()),
            arguments: serde_json::Value::Null,
        };

        let dec2 = tokio::time::timeout(Duration::from_millis(500), host.request_permission(&req2))
            .await
            .expect("second permission in same session should not block");
        match dec2 {
            AcpHostPermissionDecision::Selected { option_id, .. } => {
                assert_eq!(option_id, "allow");
            }
            other => panic!("expected cached Selected(allow), got {other:?}"),
        }
    }
}
