//! Shared state, native/ACP target resolver, workspace/notebook registry, and
//! operating mode configuration for `rago-studio-daemon`.

use std::collections::BTreeMap;
use std::path::PathBuf;
use std::sync::Arc;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use futures::stream::{BoxStream, StreamExt};
use rago::{
    AgUiTargetResolver, DataClassification, Document, KnowledgeEngine, KnowledgeQuery, Member,
    RagoError, RetrievalMode, RunAgentInput, RunContext, RunEvent, RunInput, RunOutput,
    ToolCapability,
};
use serde::{Deserialize, Serialize};
use tokio::sync::{RwLock, mpsc};
use uuid::Uuid;

use crate::acp::{
    AcpMcpServerSpec, AcpMemberAdapter, AcpProcessManager, AcpRunOverrides, PermissionMode,
};
use crate::approvals::PendingApprovalHub;
use crate::governance_service::GovernanceStudioService;
use crate::knowledge_service::KnowledgeStudioService;
use crate::pii_store::SessionPiiRegistry;
use crate::skills_service::SkillsPluginsService;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum OperatingMode {
    Local,
    Hybrid,
    AirGapped,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StudioWorkspace {
    pub id: String,
    pub name: String,
    pub root_path: String,
    pub classification: String,
    pub classification_level: u8,
    pub active_agent_id: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StudioSessionSummary {
    pub id: String,
    pub title: String,
    pub agent_id: String,
    pub mode: String,
    pub classification: String,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StudioNotebookSummary {
    pub id: String,
    pub title: String,
    pub classification: String,
    pub classification_level: u8,
    pub source_count: usize,
    pub mcp_enabled: bool,
    pub summary: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DaemonBootstrapInfo {
    pub product_name: String,
    pub version: String,
    pub operating_mode: OperatingMode,
    pub workspace: StudioWorkspace,
    pub pii_masked_count: usize,
    pub pending_approvals_count: usize,
    pub active_acp_agents: usize,
    pub tailscale_connected: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct KillSwitchReport {
    pub killed_acp_processes: usize,
    pub cancelled_approvals: usize,
    pub purged_pii_entries: usize,
    pub timestamp: DateTime<Utc>,
}

#[derive(Clone)]
pub struct StudioDaemonState {
    pub workspace_root: PathBuf,
    pub auth_token: Option<String>,
    pub operating_mode: Arc<RwLock<OperatingMode>>,
    pub workspace: Arc<RwLock<StudioWorkspace>>,
    pub sessions: Arc<RwLock<BTreeMap<String, StudioSessionSummary>>>,
    pub notebooks: Arc<RwLock<BTreeMap<String, StudioNotebookSummary>>>,
    pub acp_manager: AcpProcessManager,
    pub approvals: PendingApprovalHub,
    pub pii_registry: SessionPiiRegistry,
    pub knowledge: Arc<KnowledgeEngine>,
    pub knowledge_studio: KnowledgeStudioService,
    pub governance: GovernanceStudioService,
    pub skills: SkillsPluginsService,
}

impl StudioDaemonState {
    pub async fn new(workspace_root: PathBuf, auth_token: Option<String>) -> Self {
        let knowledge = Arc::new(KnowledgeEngine::zero_model_in_memory());

        // Seed 2 representative local Vietnamese legal/governance documents so Citations
        // and Knowledge Search work immediately in offline/demo runs.
        let _ = knowledge
            .ingest_document(&Document {
                id: "nghi-dinh-bvdlcn-2025".to_string(),
                title: "Nghi_dinh_BVDLCN_2025.pdf".to_string(),
                content: "# Chương III — Đánh giá tác động xử lý dữ liệu cá nhân\n\n\
                          ## Điều 24. Lập Hồ sơ đánh giá tác động xử lý dữ liệu cá nhân\n\
                          Cơ quan, tổ chức xử lý dữ liệu cá nhân nhạy cảm phải lập Hồ sơ đánh giá tác động \
                          và lưu trữ nhật ký đối chiếu trong tối thiểu 24 tháng trước khi vận hành chính thức.\n"
                    .to_string(),
                metadata: BTreeMap::new(),
            })
            .await;
        let _ = knowledge
            .ingest_document(&Document {
                id: "luat-ai-134-2025".to_string(),
                title: "Luat_AI_134_2025_QH15.pdf".to_string(),
                content: "# Chương II — Quản trị rủi ro hệ thống AI\n\n\
                          ## Điều 18. Báo cáo sự cố nghiêm trọng trong 72 giờ\n\
                          Hệ thống AI mức rủi ro cao bắt buộc có cơ chế giám sát con người (HITL), gắn nhãn \
                          nội dung AI và kích hoạt cảnh báo sự cố nghiêm trọng trong thời hạn 72 giờ.\n"
                    .to_string(),
                metadata: BTreeMap::new(),
            })
            .await;

        let default_ws = StudioWorkspace {
            id: "ws_dvc_2026".to_string(),
            name: "Dự án Cổng Dịch vụ Công 2026".to_string(),
            root_path: workspace_root.display().to_string(),
            classification: "NỘI BỘ".to_string(),
            classification_level: 2,
            active_agent_id: "acp:agy".to_string(),
        };

        let mut sessions = BTreeMap::new();
        sessions.insert(
            "sess_01".to_string(),
            StudioSessionSummary {
                id: "sess_01".to_string(),
                title: "Rà soát Điều 24 BVDLCN & cấu hình ACP".to_string(),
                agent_id: "acp:agy".to_string(),
                mode: "plan".to_string(),
                classification: "NỘI BỘ".to_string(),
                updated_at: Utc::now(),
            },
        );
        sessions.insert(
            "sess_02".to_string(),
            StudioSessionSummary {
                id: "sess_02".to_string(),
                title: "Kiểm tra diff PolicyGate Air-Gapped".to_string(),
                agent_id: "rago:on-prem".to_string(),
                mode: "code".to_string(),
                classification: "MẬT".to_string(),
                updated_at: Utc::now(),
            },
        );

        let mut notebooks = BTreeMap::new();
        notebooks.insert(
            "nb_bvdlcn".to_string(),
            StudioNotebookSummary {
                id: "nb_bvdlcn".to_string(),
                title: "Hồ sơ Pháp lý BVDLCN & Luật AI 2025".to_string(),
                classification: "NỘI BỘ".to_string(),
                classification_level: 2,
                source_count: 2,
                mcp_enabled: true,
                summary: "Tổng hợp Nghị định BVDLCN 2025 và Luật Trí tuệ nhân tạo 134/2025/QH15."
                    .to_string(),
            },
        );
        notebooks.insert(
            "nb_mat_csdl".to_string(),
            StudioNotebookSummary {
                id: "nb_mat_csdl".to_string(),
                title: "Kiến trúc CSDL Quốc gia (Nội bộ Mật)".to_string(),
                classification: "MẬT".to_string(),
                classification_level: 4,
                source_count: 5,
                mcp_enabled: false,
                summary: "Khóa cứng chỉ chạy với On-Prem LLM theo Luật An ninh dữ liệu 39/2026."
                    .to_string(),
            },
        );

        let pii_registry = SessionPiiRegistry::new();
        let knowledge_studio =
            KnowledgeStudioService::new(Arc::clone(&knowledge), pii_registry.clone()).await;
        let governance = GovernanceStudioService::new(&workspace_root.display().to_string());
        let skills = SkillsPluginsService::new(&workspace_root);

        // Hydrate active workspace from persisted governance state if its directory exists on disk.
        let initial_ws = match governance.active_workspace().await {
            Some(persisted) if std::path::Path::new(&persisted.root_path).is_dir() => {
                StudioWorkspace {
                    id: persisted.id,
                    name: persisted.name,
                    root_path: persisted.root_path,
                    classification: persisted.classification,
                    classification_level: persisted.classification_level,
                    active_agent_id: if persisted.air_gap_locked {
                        "rago:on-prem".to_string()
                    } else {
                        "acp:agy".to_string()
                    },
                }
            }
            _ => default_ws,
        };
        let initial_mode = if initial_ws.classification_level >= 4 {
            OperatingMode::AirGapped
        } else {
            OperatingMode::Hybrid
        };

        Self {
            workspace_root,
            auth_token,
            operating_mode: Arc::new(RwLock::new(initial_mode)),
            workspace: Arc::new(RwLock::new(initial_ws)),
            sessions: Arc::new(RwLock::new(sessions)),
            notebooks: Arc::new(RwLock::new(notebooks)),
            acp_manager: AcpProcessManager::new(),
            approvals: PendingApprovalHub::new(),
            pii_registry,
            knowledge,
            knowledge_studio,
            governance,
            skills,
        }
    }

    pub fn build_kb_mcp_spec(
        &self,
        active_workspace_root: &std::path::Path,
    ) -> Vec<AcpMcpServerSpec> {
        let exe = std::env::current_exe()
            .map(|p| p.display().to_string())
            .unwrap_or_else(|_| "rago-daemon".to_string());
        vec![AcpMcpServerSpec {
            name: "kb-mcp".to_string(),
            command: exe,
            args: vec![
                "kb-mcp".to_string(),
                "--workspace".to_string(),
                active_workspace_root.display().to_string(),
            ],
            env: Vec::new(),
        }]
    }

    /// Resolves the active Workspace's real directory on disk (falling back to daemon `--workspace`).
    pub async fn active_workspace_root(&self) -> PathBuf {
        let ws = self.workspace.read().await;
        let candidate = PathBuf::from(&ws.root_path);
        if candidate.is_dir() {
            candidate
        } else {
            self.workspace_root.clone()
        }
    }

    pub async fn execute_kill_switch(&self) -> KillSwitchReport {
        let killed_acp_processes = self.acp_manager.kill_all_active().await;
        let cancelled_approvals = self
            .approvals
            .cancel_all("Remote Kill Switch đã kích hoạt")
            .await;
        let purged_pii_entries = self.pii_registry.purge_all().await;
        KillSwitchReport {
            killed_acp_processes,
            cancelled_approvals,
            purged_pii_entries,
            timestamp: Utc::now(),
        }
    }
}

pub fn parse_classification_str(raw: &str) -> DataClassification {
    let norm = raw.trim().to_uppercase();
    match norm.as_str() {
        "1" | "PUBLIC" | "CÔNG KHAI" | "CONG KHAI" => DataClassification::Level1Public,
        "2" | "INTERNAL" | "NỘI BỘ" | "NOI BO" => DataClassification::Level2Internal,
        "3" | "RESTRICTED" | "CONFIDENTIAL" | "HẠN CHẾ" | "HAN CHE" => {
            DataClassification::Level3Confidential
        }
        "4" | "SECRET" | "MẬT" | "MAT" => DataClassification::Level4Secret,
        "5" | "TOP_SECRET" | "TỐI MẬT" | "TOI MAT" => DataClassification::Level5TopSecret,
        _ => DataClassification::Level2Internal,
    }
}

/// Dynamic AG-UI Target Resolver routing `acp:<id>` to `AcpMemberAdapter` and
/// `rago:*` / `on-prem` to `StudioLocalAssistantMember`.
#[derive(Clone)]
pub struct StudioTargetResolver {
    state: StudioDaemonState,
}

impl StudioTargetResolver {
    pub fn new(state: StudioDaemonState) -> Self {
        Self { state }
    }
}

#[async_trait]
impl AgUiTargetResolver for StudioTargetResolver {
    async fn resolve(
        &self,
        ctx: &RunContext,
        input: &RunAgentInput,
    ) -> Result<Arc<dyn Member>, RagoError> {
        let requested_id = input
            .forwarded_props
            .get("agentId")
            .and_then(|v| v.as_str())
            .map(str::to_string)
            .unwrap_or_else(|| "rago:on-prem".to_string());

        let op_mode = *self.state.operating_mode.read().await;
        if let Some(acp_id) = requested_id.strip_prefix("acp:") {
            let cfg = self
                .state
                .acp_manager
                .get_config(acp_id)
                .await
                .ok_or_else(|| {
                    RagoError::InvalidSpec(format!("Không tìm thấy external ACP agent '{acp_id}'"))
                })?;

            if op_mode == OperatingMode::AirGapped && !cfg.on_prem_verified {
                return Err(RagoError::PolicyDenied(format!(
                    "Chế độ Air-Gapped đang bật: chặn kết nối tới external cloud ACP agent '{}'",
                    cfg.display_name
                )));
            }

            let active_root = self.state.active_workspace_root().await;
            let permission_mode = match input
                .forwarded_props
                .get("permissionMode")
                .and_then(|v| v.as_str())
            {
                Some(raw) if !raw.trim().is_empty() => PermissionMode::from_str_lossy(raw),
                _ => self.state.skills.default_permission_mode().await,
            };
            let model_id = input
                .forwarded_props
                .get("modelId")
                .and_then(|v| v.as_str())
                .map(str::trim)
                .filter(|s| !s.is_empty())
                .map(str::to_string);
            let thought_level = input
                .forwarded_props
                .get("thoughtLevel")
                .and_then(|v| v.as_str())
                .map(str::trim)
                .filter(|s| !s.is_empty())
                .map(str::to_string);
            let extra_instructions = self
                .state
                .skills
                .build_active_skills_prompt(&active_root)
                .await;

            let mcp_specs = if self.state.skills.is_plugin_enabled("kb-mcp-server").await {
                self.state.build_kb_mcp_spec(&active_root)
            } else {
                Vec::new()
            };

            let adapter = AcpMemberAdapter::new(
                cfg,
                active_root,
                mcp_specs,
                self.state.acp_manager.clone(),
                self.state.approvals.clone(),
                self.state.pii_registry.clone(),
            )
            .with_overrides(AcpRunOverrides {
                permission_mode,
                model_id,
                thought_level,
                extra_instructions,
            })
            .with_governance(self.state.governance.clone());
            adapter.verify_classification_allowed(ctx.data_classification)?;
            return Ok(Arc::new(adapter));
        }

        Ok(Arc::new(StudioLocalAssistantMember {
            agent_id: requested_id,
            knowledge: Arc::clone(&self.state.knowledge),
            pii: self.state.pii_registry.clone(),
        }))
    }
}

/// Built-in local On-Prem / Knowledge-grounded Member so Desktop & Mobile work out-of-the-box
/// with real PII masking, Hybrid FTS5 search, citations, and streaming even before cloud keys exist.
struct StudioLocalAssistantMember {
    agent_id: String,
    knowledge: Arc<KnowledgeEngine>,
    pii: SessionPiiRegistry,
}

#[async_trait]
impl Member for StudioLocalAssistantMember {
    fn id(&self) -> &str {
        &self.agent_id
    }

    fn name(&self) -> &str {
        "On-Prem LLM (Rago Local)"
    }

    fn capabilities(&self) -> &[ToolCapability] {
        &[]
    }

    async fn run(&self, ctx: RunContext, input: RunInput) -> Result<RunOutput, RagoError> {
        let mut stream = self.run_stream(ctx, input).await?;
        let mut out = String::new();
        let mut done: Option<RunOutput> = None;
        while let Some(evt) = stream.next().await {
            match evt? {
                RunEvent::TextDelta { text } => out.push_str(&text),
                RunEvent::RunCompleted { output } => done = Some(output),
                _ => {}
            }
        }
        Ok(done.unwrap_or_else(|| RunOutput {
            run_id: Uuid::new_v4().to_string(),
            text: out,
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
        let agent_id = self.agent_id.clone();
        let knowledge = Arc::clone(&self.knowledge);
        let pii = self.pii.clone();
        let run_id = ctx.run_id.clone();
        let session_id = ctx.session_id.clone();
        let query_text = input.message.clone();

        let (tx, rx) = mpsc::channel::<Result<RunEvent, RagoError>>(64);
        tokio::spawn(async move {
            let _ = tx
                .send(Ok(RunEvent::RunStarted {
                    run_id: run_id.clone(),
                    session_id: session_id.clone(),
                    agent_id: agent_id.clone(),
                }))
                .await;

            let (masked, newly_masked) = pii.mask_for_session(&session_id, &query_text).await;
            let _ = tx
                .send(Ok(RunEvent::ThinkingDelta {
                    text: format!(
                        "Đang kiểm tra MaskVault ({newly_masked} thực thể mới) và truy vấn Kho Tri thức cục bộ...\n"
                    ),
                }))
                .await;

            let call_id = format!("kb_{}", Uuid::new_v4().simple());
            let _ = tx
                .send(Ok(RunEvent::ToolCallRequested {
                    call_id: call_id.clone(),
                    tool_name: "mcp: search_knowledge".to_string(),
                    args_redacted: serde_json::json!({ "query": masked }),
                }))
                .await;

            let kb_query = KnowledgeQuery {
                text: masked.clone(),
                top_k: 3,
                namespace: None,
            };
            let search_res = knowledge
                .search_hybrid(&ctx, &kb_query, Some(RetrievalMode::LexicalOnly))
                .await;

            let (reply, citation_count) = match search_res {
                Ok(res) if !res.hits.is_empty() => {
                    let top = &res.hits[0];
                    let _ = tx
                        .send(Ok(RunEvent::ToolCallCompleted {
                            call_id,
                            tool_name: "mcp: search_knowledge".to_string(),
                            is_error: false,
                            duration_ms: 42,
                            output: Some(format!(
                                "Tìm thấy {} đoạn trích dẫn phù hợp",
                                res.hits.len()
                            )),
                        }))
                        .await;
                    let answer = format!(
                        "Dựa trên tài liệu nội bộ **{}** [1]:\n\n> {}\n\n*(Đã bảo vệ qua MaskVault • Route: On-Prem Local)*",
                        top.doc_id,
                        top.text.trim()
                    );
                    (answer, res.hits.len())
                }
                _ => {
                    let _ = tx
                        .send(Ok(RunEvent::ToolCallCompleted {
                            call_id,
                            tool_name: "mcp: search_knowledge".to_string(),
                            is_error: false,
                            duration_ms: 18,
                            output: Some("Không có đoạn trích khớp trực tiếp".to_string()),
                        }))
                        .await;
                    let answer = format!(
                        "Đã nhận yêu cầu (đã qua MaskVault cục bộ): `{masked}`.\n\n\
                         Bạn có thể nạp thêm tài liệu vào Sổ tay cục bộ hoặc chọn một external ACP agent (`agy acp`, `claude-agent-acp`, `pi-acp`) ở thanh chọn Agent phía trên."
                    );
                    (answer, 0)
                }
            };

            let _ = tx
                .send(Ok(RunEvent::TextDelta {
                    text: reply.clone(),
                }))
                .await;

            let _ = tx
                .send(Ok(RunEvent::RunCompleted {
                    output: RunOutput {
                        run_id,
                        text: format!("{reply} (citations={citation_count})"),
                        usage: Default::default(),
                        turns: 1,
                        messages: Vec::new(),
                        metadata: BTreeMap::new(),
                    },
                }))
                .await;
        });

        let stream = futures::stream::unfold(rx, |mut rx| async {
            rx.recv().await.map(|item| (item, rx))
        })
        .boxed();
        Ok(stream)
    }
}
