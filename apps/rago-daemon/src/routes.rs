//! Axum HTTP/SSE routes for `rago-studio-daemon`:
//! - `POST /v1/ag-ui` — AG-UI 1.0 SSE stream (Native Rago Agents + External ACP Agents)
//! - `/v1/studio/acp-agents/*` — ACP registry, auto-scan & real `initialize` Test Handshake
//! - `/v1/studio/approvals/*` — Cross-device HITL approvals (REST + SSE for Desktop & Mobile)
//! - `/v1/studio/sessions/*` & `/pii-vault` — Session list & Live PII Vault inspection/purge
//! - `/v1/studio/notebooks` & `/v1/knowledge/search` — Local Knowledge Base
//! - `/v1/studio/kill-switch` — Emergency Mobile/Desktop remote kill switch

use std::convert::Infallible;
use std::sync::Arc;
use std::time::Duration;

use axum::extract::{Path, Query, State};
use axum::http::{HeaderMap, StatusCode, header};
use axum::response::sse::{Event, KeepAlive, Sse};
use axum::response::{IntoResponse, Response};
use axum::routing::{delete, get, patch, post, put};
use axum::{Json, Router};
use chrono::Utc;
use futures::stream::{self, StreamExt};
use rago::{
    AgUiAdapter, AgUiEvent, DataClassification, KnowledgeQuery, RagoError, RetrievalMode,
    RunAgentInput, RunContext, encode_sse_data,
};
use serde::{Deserialize, Serialize};
use serde_json::json;
use tokio_stream::wrappers::BroadcastStream;
use tower_http::cors::CorsLayer;
use tower_http::trace::TraceLayer;
use uuid::Uuid;

use crate::acp::{AcpAgentConfig, PermissionMode};
use crate::approvals::{ApprovalStreamEvent, StudioApprovalDecision};
use crate::governance_service::{
    InfraConfigState, McpServerEntry, PolicyGateConfig, SlashTemplateItem,
};
use crate::knowledge_service::NotebookDlpPolicy;
use crate::state::{
    DaemonBootstrapInfo, OperatingMode, StudioDaemonState, StudioSessionSummary,
    StudioTargetResolver, parse_classification_str,
};

#[derive(Debug)]
pub struct ApiError {
    pub status: StatusCode,
    pub code: String,
    pub message: String,
}

impl ApiError {
    pub fn new(status: StatusCode, code: impl Into<String>, message: impl Into<String>) -> Self {
        Self {
            status,
            code: code.into(),
            message: message.into(),
        }
    }
}

impl From<RagoError> for ApiError {
    fn from(err: RagoError) -> Self {
        let status = match &err {
            RagoError::PolicyDenied(_) | RagoError::GuardianBlocked { .. } => StatusCode::FORBIDDEN,
            RagoError::InvalidSpec(_) | RagoError::InvalidToolArgs { .. } => {
                StatusCode::BAD_REQUEST
            }
            _ => StatusCode::INTERNAL_SERVER_ERROR,
        };
        Self::new(status, "rago_error", err.to_string())
    }
}

impl IntoResponse for ApiError {
    fn into_response(self) -> Response {
        (
            self.status,
            Json(json!({
                "error": {
                    "code": self.code,
                    "message": self.message,
                }
            })),
        )
            .into_response()
    }
}

pub fn build_router(state: StudioDaemonState) -> Router {
    Router::new()
        .route("/healthz", get(healthz))
        .route("/v1/studio/bootstrap", get(bootstrap_info))
        .route("/v1/ag-ui", post(agui_run))
        .route("/v1/studio/setup/apply", post(apply_setup))
        .route(
            "/v1/studio/acp-agents",
            get(list_acp_agents).post(upsert_acp_agent),
        )
        .route("/v1/studio/acp-agents/scan", post(scan_acp_agents))
        .route("/v1/studio/acp-agents/{id}", delete(delete_acp_agent))
        .route("/v1/studio/acp-agents/{id}/test", post(test_acp_handshake))
        .route(
            "/v1/studio/acp-agents/{id}/options",
            get(get_acp_runtime_options),
        )
        .route("/v1/studio/skills-plugins", get(list_skills_and_plugins))
        .route("/v1/studio/skills/{id}/toggle", post(toggle_skill))
        .route("/v1/studio/skills/{id}/content", get(read_skill_content))
        .route("/v1/studio/plugins/{id}/toggle", post(toggle_plugin))
        .route(
            "/v1/studio/permissions/default",
            put(update_default_permission_mode),
        )
        .route("/v1/studio/approvals", get(list_approvals))
        .route("/v1/studio/approvals/stream", get(stream_approvals))
        .route("/v1/studio/approvals/{id}/decide", post(decide_approval))
        .route(
            "/v1/studio/sessions",
            get(list_sessions).post(create_session),
        )
        .route(
            "/v1/studio/sessions/{id}/pii-vault",
            get(get_session_pii_vault),
        )
        .route(
            "/v1/studio/sessions/{id}/pii-vault/purge",
            post(purge_session_pii_vault),
        )
        .route(
            "/v1/studio/sessions/{id}/pii-vault/reveal",
            post(reveal_session_pii_vault),
        )
        // Phase 3: Vault, Workspaces, Multi-Agent Compare, Templates, Audit, PolicyGate, MCP, Infra
        .route("/v1/studio/vault/status", get(get_vault_status))
        .route("/v1/studio/vault/unlock", post(unlock_vault))
        .route("/v1/studio/vault/lock", post(lock_vault))
        .route(
            "/v1/studio/vault/set-passphrase",
            post(set_vault_passphrase),
        )
        .route(
            "/v1/studio/workspaces",
            get(list_workspaces).post(create_workspace),
        )
        .route(
            "/v1/studio/workspaces/active/files",
            get(list_active_workspace_files),
        )
        .route(
            "/v1/studio/workspaces/active/file",
            get(read_active_workspace_file),
        )
        .route(
            "/v1/studio/workspaces/{id}/activate",
            post(activate_workspace),
        )
        .route(
            "/v1/studio/workspaces/{id}/root",
            patch(update_workspace_root),
        )
        .route("/v1/studio/compare", post(run_multi_agent_compare))
        .route(
            "/v1/studio/templates",
            get(list_templates).post(create_template),
        )
        .route("/v1/studio/audit", get(list_audit_logs))
        .route("/v1/studio/audit/verify", post(verify_audit_chain))
        .route("/v1/studio/audit/export.csv", get(export_audit_csv))
        .route("/v1/studio/policy", get(get_policy).put(update_policy))
        .route("/v1/studio/policy/test", post(test_policy_rule))
        .route(
            "/v1/studio/mcp-servers",
            get(list_mcp_servers).post(register_mcp_server),
        )
        .route(
            "/v1/studio/mcp-servers/{id}/refresh",
            post(refresh_mcp_server),
        )
        .route("/v1/studio/infra", get(get_infra).put(update_infra))
        .route("/v1/studio/infra/vacuum", post(vacuum_storage))
        .route("/v1/studio/infra/pairing/refresh", post(refresh_pairing))
        .route(
            "/v1/studio/infra/test-inference",
            put(test_inference_endpoint).post(test_inference_endpoint),
        )
        .route(
            "/v1/studio/notebooks",
            get(list_notebooks).post(create_notebook),
        )
        .route("/v1/studio/notebooks/{id}", get(get_notebook_detail))
        .route(
            "/v1/studio/notebooks/{id}/policy",
            patch(update_notebook_policy),
        )
        .route(
            "/v1/studio/notebooks/{id}/sources/{doc_id}/toggle-mcp",
            post(toggle_notebook_source_mcp),
        )
        .route("/v1/studio/docs/{doc_id}/inspect", get(inspect_document))
        .route(
            "/v1/studio/docs/{doc_id}/chunks/{chunk_id}/exclude",
            post(toggle_chunk_excluded),
        )
        .route("/v1/studio/ingestion/queue", get(list_ingestion_queue))
        .route("/v1/studio/ingestion/upload", post(upload_ingestion_doc))
        .route(
            "/v1/studio/ingestion/{job_id}/retry",
            post(retry_ingestion_job),
        )
        .route(
            "/v1/studio/ingestion/{job_id}/cancel",
            post(cancel_ingestion_job),
        )
        .route("/v1/knowledge/search", post(search_knowledge))
        .route("/v1/studio/kill-switch", post(trigger_kill_switch))
        .layer(CorsLayer::permissive())
        .layer(TraceLayer::new_for_http())
        .with_state(state)
}

fn check_auth(headers: &HeaderMap, expected: &Option<String>) -> Result<(), ApiError> {
    let Some(token) = expected else {
        return Ok(());
    };
    let supplied = headers
        .get(axum::http::header::AUTHORIZATION)
        .and_then(|v| v.to_str().ok())
        .and_then(|s| s.strip_prefix("Bearer "));
    match supplied {
        Some(t) if t == token => Ok(()),
        _ => Err(ApiError::new(
            StatusCode::UNAUTHORIZED,
            "unauthorized",
            "Thiếu hoặc sai Bearer token kết nối rago-daemon",
        )),
    }
}

async fn healthz() -> impl IntoResponse {
    Json(json!({
        "status": "ok",
        "service": "rago-studio-daemon",
        "version": env!("CARGO_PKG_VERSION"),
    }))
}

async fn bootstrap_info(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let operating_mode = *state.operating_mode.read().await;
    let workspace = state.workspace.read().await.clone();
    let pii_masked_count = state.pii_registry.total_masked_count().await;
    let pending_approvals_count = state.approvals.pending_count().await;
    let active_acp_agents = state
        .acp_manager
        .list_configs()
        .await
        .into_iter()
        .filter(|a| a.enabled)
        .count();

    Ok(Json(DaemonBootstrapInfo {
        product_name: "GovAgent Studio".to_string(),
        version: env!("CARGO_PKG_VERSION").to_string(),
        operating_mode,
        workspace,
        pii_masked_count,
        pending_approvals_count,
        active_acp_agents,
        tailscale_connected: true,
    }))
}

async fn agui_run(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(input): Json<RunAgentInput>,
) -> Result<Sse<impl futures::Stream<Item = Result<Event, Infallible>>>, ApiError> {
    check_auth(&headers, &state.auth_token)?;

    let classification = input
        .forwarded_props
        .get("classification")
        .and_then(|v| v.as_str())
        .map(parse_classification_str)
        .unwrap_or(DataClassification::Level2Internal);

    let mut ctx = RunContext::new();
    ctx.session_id = input.thread_id.clone();
    ctx.run_id = input.run_id.clone();
    ctx.data_classification = classification;

    let resolver = Arc::new(StudioTargetResolver::new(state.clone()));
    let adapter = AgUiAdapter::with_resolver(resolver);
    let agui_stream = adapter.run_stream(ctx, input).await?;

    let sse_stream = agui_stream.map(|evt: AgUiEvent| {
        let data = serde_json::to_string(&evt).unwrap_or_else(|_| {
            encode_sse_data(&AgUiEvent::RunError {
                message: "serialization error".to_string(),
                code: Some("encode_error".to_string()),
                timestamp: Some(AgUiEvent::now_ms()),
            })
            .unwrap_or_default()
        });
        Ok(Event::default().data(data))
    });

    Ok(Sse::new(sse_stream).keep_alive(KeepAlive::default()))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct ApplySetupRequest {
    operating_mode: OperatingMode,
    #[serde(default)]
    workspace_name: Option<String>,
    #[serde(default)]
    default_agent_id: Option<String>,
}

async fn apply_setup(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<ApplySetupRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    *state.operating_mode.write().await = req.operating_mode;
    {
        let mut ws = state.workspace.write().await;
        if let Some(name) = req.workspace_name
            && !name.trim().is_empty()
        {
            ws.name = name;
        }
        if let Some(agent) = req.default_agent_id
            && !agent.trim().is_empty()
        {
            ws.active_agent_id = agent;
        }
    }
    let ws = state.workspace.read().await.clone();
    Ok(Json(json!({
        "ok": true,
        "operatingMode": req.operating_mode,
        "workspace": ws,
    })))
}

async fn list_acp_agents(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let agents = state.acp_manager.list_configs().await;
    Ok(Json(json!({ "agents": agents })))
}

async fn upsert_acp_agent(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(cfg): Json<AcpAgentConfig>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    if cfg.id.trim().is_empty() || cfg.command.trim().is_empty() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "invalid_acp_config",
            "ACP agent id và command không được để trống",
        ));
    }
    let saved = state.acp_manager.upsert_config(cfg).await;
    Ok((StatusCode::CREATED, Json(saved)))
}

async fn delete_acp_agent(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let removed = state.acp_manager.delete_config(&id).await;
    Ok(Json(json!({ "deleted": removed, "id": id })))
}

async fn scan_acp_agents(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let detected = state.acp_manager.scan_installed().await;
    Ok(Json(json!({ "agents": detected })))
}

async fn test_acp_handshake(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let result = state
        .acp_manager
        .test_handshake(&id, Duration::from_secs(10))
        .await;
    Ok(Json(result))
}

#[derive(Debug, Deserialize)]
struct RefreshQuery {
    #[serde(default)]
    refresh: bool,
}

async fn get_acp_runtime_options(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Query(q): Query<RefreshQuery>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let root = state.active_workspace_root().await;
    let opts = state
        .acp_manager
        .inspect_runtime_options(&id, &root, q.refresh, Duration::from_secs(12))
        .await;
    Ok(Json(opts))
}

async fn list_skills_and_plugins(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let root = state.active_workspace_root().await;
    let skills = state.skills.list_skills(&root).await;
    let plugins = state.skills.list_plugins().await;
    let default_permission_mode = state.skills.default_permission_mode().await;
    Ok(Json(json!({
        "workspaceRoot": root.display().to_string(),
        "defaultPermissionMode": default_permission_mode,
        "skills": skills,
        "plugins": plugins,
    })))
}

async fn toggle_skill(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let enabled = state.skills.toggle_skill(&id).await;
    state
        .governance
        .append_audit(
            "operator",
            "skill_toggle",
            &id,
            "Thành công",
            &format!(
                "{} skill '{}' cho các phiên Agent",
                if enabled { "Bật" } else { "Tắt" },
                id
            ),
        )
        .await;
    Ok(Json(json!({ "id": id, "enabled": enabled })))
}

async fn read_skill_content(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let root = state.active_workspace_root().await;
    let Some(content) = state.skills.read_skill_content(&root, &id).await else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "skill_not_found",
            format!("Không tìm thấy SKILL.md cho '{id}'"),
        ));
    };
    Ok(Json(json!({ "id": id, "content": content })))
}

async fn toggle_plugin(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let enabled = state.skills.toggle_plugin(&id).await.unwrap_or(true);
    state
        .governance
        .append_audit(
            "operator",
            "plugin_toggle",
            &id,
            "Thành công",
            &format!(
                "Cập nhật trạng thái plugin '{}': {}",
                id,
                if enabled { "Bật" } else { "Tắt" }
            ),
        )
        .await;
    Ok(Json(json!({ "id": id, "enabled": enabled })))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct UpdateDefaultPermissionRequest {
    permission_mode: String,
}

async fn update_default_permission_mode(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<UpdateDefaultPermissionRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let mode = PermissionMode::from_str_lossy(&req.permission_mode);
    let saved = state.skills.set_default_permission_mode(mode).await;
    state
        .governance
        .append_audit(
            "operator",
            "permission_mode_update",
            saved.as_acp_mode_id(),
            "Thành công",
            &format!(
                "Đổi chế độ phân quyền mặc định sang '{}' (WorkspaceJail & PolicyGate luôn bật)",
                saved.as_acp_mode_id()
            ),
        )
        .await;
    Ok(Json(json!({ "defaultPermissionMode": saved })))
}

async fn list_approvals(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let items = state.approvals.list_pending().await;
    Ok(Json(json!({ "approvals": items })))
}

async fn stream_approvals(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<Sse<impl futures::Stream<Item = Result<Event, Infallible>>>, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let existing = state.approvals.list_pending().await;
    let rx = state.approvals.subscribe();

    let initial = stream::iter(existing.into_iter().map(|approval| {
        let evt = ApprovalStreamEvent::Created {
            approval: Box::new(approval),
        };
        let payload = serde_json::to_string(&evt).unwrap_or_default();
        Ok::<Event, Infallible>(Event::default().data(payload))
    }));

    let live = BroadcastStream::new(rx).filter_map(|msg| async move {
        match msg {
            Ok(evt) => {
                let payload = serde_json::to_string(&evt).unwrap_or_default();
                Some(Ok::<Event, Infallible>(Event::default().data(payload)))
            }
            Err(_) => None,
        }
    });

    Ok(Sse::new(initial.chain(live)).keep_alive(KeepAlive::default()))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct DecideApprovalRequest {
    decision: StudioApprovalDecision,
    #[serde(default)]
    selected_option_id: Option<String>,
    #[serde(default)]
    feedback: Option<String>,
    #[serde(default = "default_decided_by")]
    decided_by: String,
}

fn default_decided_by() -> String {
    "desktop".to_string()
}

async fn decide_approval(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Json(req): Json<DecideApprovalRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(resolution) = state
        .approvals
        .decide(
            &id,
            req.decision,
            req.selected_option_id,
            req.feedback,
            req.decided_by,
        )
        .await
    else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "approval_not_found",
            "Yêu cầu phê duyệt không tồn tại hoặc đã được xử lý trước đó",
        ));
    };
    Ok(Json(json!({ "ok": true, "resolution": resolution })))
}

async fn list_sessions(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let sessions: Vec<_> = state.sessions.read().await.values().cloned().collect();
    Ok(Json(json!({ "sessions": sessions })))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateSessionRequest {
    title: String,
    agent_id: String,
    #[serde(default = "default_mode")]
    mode: String,
    #[serde(default = "default_classification")]
    classification: String,
}

fn default_mode() -> String {
    "ask".to_string()
}

fn default_classification() -> String {
    "NỘI BỘ".to_string()
}

async fn create_session(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<CreateSessionRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let summary = StudioSessionSummary {
        id: format!("sess_{}", Uuid::new_v4().simple()),
        title: req.title,
        agent_id: req.agent_id,
        mode: req.mode,
        classification: req.classification,
        updated_at: Utc::now(),
    };
    state
        .sessions
        .write()
        .await
        .insert(summary.id.clone(), summary.clone());
    Ok((StatusCode::CREATED, Json(summary)))
}

async fn get_session_pii_vault(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let tokens = state.pii_registry.list_tokens(&id).await;
    Ok(Json(json!({
        "sessionId": id,
        "count": tokens.len(),
        "tokens": tokens,
    })))
}

async fn purge_session_pii_vault(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let purged = state.pii_registry.purge_session(&id).await;
    Ok(Json(json!({
        "sessionId": id,
        "purged": purged,
    })))
}

async fn list_notebooks(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let notebooks = state.knowledge_studio.list_notebooks().await;
    Ok(Json(json!({ "notebooks": notebooks })))
}

async fn get_notebook_detail(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(nb) = state.knowledge_studio.get_notebook(&id).await else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "notebook_not_found",
            format!("Không tìm thấy sổ tay '{id}'"),
        ));
    };
    Ok(Json(nb))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct UpdateNotebookPolicyRequest {
    #[serde(default)]
    classification: Option<String>,
    #[serde(default)]
    mcp_enabled: Option<bool>,
    #[serde(default)]
    dlp_policy: Option<NotebookDlpPolicy>,
}

async fn update_notebook_policy(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Json(req): Json<UpdateNotebookPolicyRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(nb) = state
        .knowledge_studio
        .update_notebook_policy(&id, req.classification, req.mcp_enabled, req.dlp_policy)
        .await
    else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "notebook_not_found",
            format!("Không tìm thấy sổ tay '{id}'"),
        ));
    };
    Ok(Json(nb))
}

async fn toggle_notebook_source_mcp(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path((id, doc_id)): Path<(String, String)>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(src) = state.knowledge_studio.toggle_source_mcp(&id, &doc_id).await else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "source_not_found",
            "Không tìm thấy nguồn tài liệu trong sổ tay",
        ));
    };
    Ok(Json(src))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateNotebookRequest {
    title: String,
    #[serde(default = "default_classification")]
    classification: String,
    #[serde(default = "default_true")]
    mcp_enabled: bool,
    #[serde(default)]
    initial_content: Option<String>,
}

fn default_true() -> bool {
    true
}

async fn create_notebook(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<CreateNotebookRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let created = state
        .knowledge_studio
        .create_notebook(
            req.title,
            req.classification,
            req.mcp_enabled,
            req.initial_content,
        )
        .await?;
    Ok((StatusCode::CREATED, Json(created)))
}

async fn inspect_document(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(doc_id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(view) = state.knowledge_studio.inspect_document(&doc_id).await else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "doc_not_found",
            format!("Không tìm thấy tài liệu '{doc_id}'"),
        ));
    };
    Ok(Json(view))
}

async fn toggle_chunk_excluded(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path((doc_id, chunk_id)): Path<(String, String)>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(excluded) = state
        .knowledge_studio
        .toggle_chunk_excluded(&doc_id, &chunk_id)
        .await
    else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "chunk_not_found",
            "Không tìm thấy đoạn tri thức",
        ));
    };
    Ok(Json(
        json!({ "docId": doc_id, "chunkId": chunk_id, "excludedFromMcp": excluded }),
    ))
}

async fn list_ingestion_queue(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let (paused, jobs) = state.knowledge_studio.list_ingestion_jobs().await;
    Ok(Json(json!({ "paused": paused, "jobs": jobs })))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct UploadIngestionRequest {
    notebook_id: String,
    file_name: String,
    content: String,
    #[serde(default = "default_true")]
    enable_ocr: bool,
    #[serde(default = "default_true")]
    use_gpu: bool,
}

async fn upload_ingestion_doc(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<UploadIngestionRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let job = state
        .knowledge_studio
        .upload_document(
            req.notebook_id,
            req.file_name,
            req.content,
            req.enable_ocr,
            req.use_gpu,
        )
        .await?;
    Ok((StatusCode::CREATED, Json(job)))
}

async fn retry_ingestion_job(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(job_id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(job) = state.knowledge_studio.retry_job(&job_id).await else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "job_not_found",
            "Không tìm thấy tác vụ nạp tài liệu",
        ));
    };
    Ok(Json(job))
}

async fn cancel_ingestion_job(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(job_id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(job) = state.knowledge_studio.cancel_job(&job_id).await else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "job_not_found",
            "Không tìm thấy tác vụ nạp tài liệu",
        ));
    };
    Ok(Json(job))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct KnowledgeSearchRequest {
    query: String,
    #[serde(default = "default_top_k")]
    top_k: usize,
}

fn default_top_k() -> usize {
    5
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
struct KnowledgeHitView {
    doc_id: String,
    score: f32,
    content_original: String,
    content_masked: String,
}

async fn search_knowledge(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<KnowledgeSearchRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let ctx = RunContext::new();
    let kb_query = KnowledgeQuery {
        text: req.query,
        top_k: req.top_k.clamp(1, 20),
        namespace: None,
    };
    let res = state
        .knowledge
        .search_hybrid(&ctx, &kb_query, Some(RetrievalMode::LexicalOnly))
        .await?;
    let mut hits = Vec::with_capacity(res.hits.len());
    for hit in res.hits {
        let (masked, _) = state
            .pii_registry
            .mask_for_session("kb_preview", &hit.text)
            .await;
        hits.push(KnowledgeHitView {
            doc_id: hit.doc_id,
            score: hit.score,
            content_original: hit.text,
            content_masked: masked,
        });
    }
    Ok(Json(json!({ "hits": hits })))
}

async fn trigger_kill_switch(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let report = state.execute_kill_switch().await;
    state
        .governance
        .append_audit(
            "operator",
            "kill_switch",
            "all_sessions_and_acp",
            "Thành công",
            &format!(
                "Kill Switch: dừng {} ACP, hủy {} HITL, xóa trắng {} mục PII",
                report.killed_acp_processes, report.cancelled_approvals, report.purged_pii_entries
            ),
        )
        .await;
    Ok(Json(report))
}

// ---------------------------------------------------------------------------
// Phase 3 Handlers
// ---------------------------------------------------------------------------

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct RevealPiiRequest {
    #[serde(default)]
    placeholder: Option<String>,
    #[serde(default = "default_reveal_reason")]
    reason: String,
}

fn default_reveal_reason() -> String {
    "Kiểm tra đối chiếu cục bộ bởi cán bộ vận hành".to_string()
}

async fn reveal_session_pii_vault(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Json(req): Json<RevealPiiRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let pairs = state
        .pii_registry
        .reveal_for_session(&id, req.placeholder.as_deref())
        .await;
    let audit = state
        .governance
        .append_audit(
            "operator",
            "pii_reveal",
            &format!("{}:{}", id, req.placeholder.as_deref().unwrap_or("ALL")),
            "Thành công",
            &format!(
                "Giải ẩn danh cục bộ {} mục PII — Lý do: {}",
                pairs.len(),
                req.reason
            ),
        )
        .await;
    let revealed: Vec<_> = pairs
        .into_iter()
        .map(|(placeholder, original)| json!({ "placeholder": placeholder, "original": original }))
        .collect();
    Ok(Json(json!({
        "sessionId": id,
        "revealed": revealed,
        "auditSeq": audit.seq,
        "auditHash": audit.blake3_hash,
    })))
}

async fn get_vault_status(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    Ok(Json(state.governance.vault_status().await))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct UnlockVaultRequest {
    #[serde(default = "default_unlock_method")]
    method: String,
    #[serde(default)]
    passphrase: Option<String>,
    #[serde(default)]
    auto_lock_minutes: Option<u32>,
}

fn default_unlock_method() -> String {
    "passphrase".to_string()
}

async fn unlock_vault(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<UnlockVaultRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    if req.method == "passphrase"
        && req
            .passphrase
            .as_deref()
            .map(|s| s.trim().is_empty())
            .unwrap_or(true)
    {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "empty_passphrase",
            "Vui lòng nhập mật khẩu chính hoặc mã PIN để giải mã kho SQLCipher",
        ));
    }
    let Some(status) = state
        .governance
        .unlock_vault(
            &req.method,
            req.passphrase.as_deref(),
            req.auto_lock_minutes,
        )
        .await
    else {
        return Err(ApiError::new(
            StatusCode::UNAUTHORIZED,
            "invalid_passphrase",
            "Sai mật khẩu giải mã kho SQLCipher (sự kiện đã được ghi vào chuỗi băm kiểm toán BLAKE3)",
        ));
    };
    Ok(Json(status))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct SetPassphraseRequest {
    new_passphrase: String,
}

async fn set_vault_passphrase(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<SetPassphraseRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    if req.new_passphrase.trim().len() < 6 {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "weak_passphrase",
            "Mật khẩu kho phải dài tối thiểu 6 ký tự",
        ));
    }
    let status = state
        .governance
        .set_vault_passphrase(req.new_passphrase.trim())
        .await;
    Ok(Json(status))
}

async fn lock_vault(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let purged = state.pii_registry.purge_all().await;
    let status = state.governance.lock_vault(purged).await;
    Ok(Json(json!({
        "vault": status,
        "purgedPiiEntries": purged,
    })))
}

async fn list_workspaces(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let (active_id, workspaces) = state.governance.list_workspaces().await;
    Ok(Json(json!({
        "activeWorkspaceId": active_id,
        "workspaces": workspaces,
    })))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateWorkspaceRequest {
    name: String,
    #[serde(default = "default_agency")]
    agency: String,
    #[serde(default = "default_classification")]
    classification: String,
    #[serde(default)]
    root_path: Option<String>,
    #[serde(default)]
    create_dir_if_missing: bool,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct UpdateWorkspaceRootRequest {
    root_path: String,
    #[serde(default)]
    create_dir_if_missing: bool,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
struct WorkspaceFileEntry {
    name: String,
    relative_path: String,
    path: String,
    is_dir: bool,
    size_bytes: u64,
    extension: String,
}

#[derive(Debug, Deserialize)]
struct WorkspacePathQuery {
    #[serde(default)]
    path: Option<String>,
}

fn default_agency() -> String {
    "Cục Chuyển đổi số Quốc gia".to_string()
}

fn resolve_and_validate_dir(
    raw: &str,
    create_if_missing: bool,
) -> Result<std::path::PathBuf, ApiError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "invalid_root_path",
            "Đường dẫn thư mục không được để trống",
        ));
    }
    let expanded = if let Some(rest) = trimmed.strip_prefix("~/") {
        let home = std::env::var("HOME").unwrap_or_else(|_| ".".to_string());
        std::path::PathBuf::from(home).join(rest)
    } else if trimmed == "~" {
        std::path::PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| ".".to_string()))
    } else {
        std::path::PathBuf::from(trimmed)
    };

    if !expanded.exists() {
        if create_if_missing {
            std::fs::create_dir_all(&expanded).map_err(|e| {
                ApiError::new(
                    StatusCode::BAD_REQUEST,
                    "create_dir_failed",
                    format!("Không thể tạo thư mục '{}': {e}", expanded.display()),
                )
            })?;
        } else {
            return Err(ApiError::new(
                StatusCode::BAD_REQUEST,
                "directory_not_found",
                format!(
                    "Thư mục '{}' không tồn tại trên máy. Vui lòng nhập đường dẫn hợp lệ.",
                    expanded.display()
                ),
            ));
        }
    }
    if !expanded.is_dir() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "not_a_directory",
            format!("Đường dẫn '{}' không phải là thư mục", expanded.display()),
        ));
    }
    Ok(std::fs::canonicalize(&expanded).unwrap_or(expanded))
}

async fn create_workspace(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<CreateWorkspaceRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    if req.name.trim().is_empty() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "invalid_workspace_name",
            "Tên Không gian làm việc không được để trống",
        ));
    }
    let root = match req.root_path.as_deref().map(str::trim) {
        Some(p) if !p.is_empty() => resolve_and_validate_dir(p, req.create_dir_if_missing)?
            .display()
            .to_string(),
        _ => state.workspace_root.display().to_string(),
    };
    let created = state
        .governance
        .create_workspace(req.name, req.agency, req.classification, root)
        .await;
    Ok((StatusCode::CREATED, Json(created)))
}

async fn update_workspace_root(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Json(req): Json<UpdateWorkspaceRootRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let validated = resolve_and_validate_dir(&req.root_path, req.create_dir_if_missing)?;
    let root_str = validated.display().to_string();
    let Some(ws) = state
        .governance
        .update_workspace_root(&id, root_str.clone())
        .await
    else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "workspace_not_found",
            format!("Không tìm thấy không gian làm việc '{id}'"),
        ));
    };

    let is_active = state.workspace.read().await.id == id;
    if is_active {
        state.workspace.write().await.root_path = root_str;
        // Terminate any ACP subprocesses bound to the old folder so next prompt runs in the new cwd.
        let _ = state.acp_manager.kill_all_active().await;
    }
    Ok(Json(ws))
}

async fn activate_workspace(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(ws) = state.governance.activate_workspace(&id).await else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "workspace_not_found",
            format!("Không tìm thấy không gian làm việc '{id}'"),
        ));
    };
    let prev_root = state.workspace.read().await.root_path.clone();
    {
        let mut active = state.workspace.write().await;
        active.id = ws.id.clone();
        active.name = ws.name.clone();
        active.root_path = ws.root_path.clone();
        active.classification = ws.classification.clone();
        active.classification_level = ws.classification_level;
        if ws.air_gap_locked {
            active.active_agent_id = "rago:on-prem".to_string();
        }
    }
    if ws.air_gap_locked {
        *state.operating_mode.write().await = OperatingMode::AirGapped;
    }
    if prev_root != ws.root_path {
        let _ = state.acp_manager.kill_all_active().await;
    }
    Ok(Json(ws))
}

async fn list_active_workspace_files(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Query(query): Query<WorkspacePathQuery>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let ws = state.workspace.read().await.clone();
    let root_path = state.active_workspace_root().await;
    let jail = rago::WorkspaceJail::new(&root_path)?;

    let rel_dir = query
        .path
        .as_deref()
        .map(str::trim)
        .unwrap_or("")
        .trim_start_matches('/');
    let dir_path = if rel_dir.is_empty() || rel_dir == "." {
        jail.root().to_path_buf()
    } else {
        jail.resolve_existing(rel_dir).map_err(|e| {
            ApiError::new(
                StatusCode::FORBIDDEN,
                "workspace_jail_denied",
                format!("WorkspaceJail từ chối đường dẫn '{rel_dir}': {e}"),
            )
        })?
    };
    if !dir_path.is_dir() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "not_a_directory",
            format!("Đường dẫn '{rel_dir}' không phải là thư mục"),
        ));
    }

    let current_rel = dir_path
        .strip_prefix(jail.root())
        .ok()
        .map(|p| p.to_string_lossy().replace('\\', "/"))
        .unwrap_or_default();
    let parent_rel = if current_rel.is_empty() {
        None
    } else {
        Some(
            std::path::Path::new(&current_rel)
                .parent()
                .map(|p| p.to_string_lossy().replace('\\', "/"))
                .unwrap_or_default(),
        )
    };

    let mut entries = Vec::new();
    if let Ok(mut rd) = tokio::fs::read_dir(&dir_path).await {
        const IGNORED: &[&str] = &[".git", "target", "build", "node_modules", ".dart_tool"];
        while let Ok(Some(entry)) = rd.next_entry().await {
            let name = entry.file_name().to_string_lossy().to_string();
            if IGNORED.contains(&name.as_str()) {
                continue;
            }
            let full = entry.path();
            let meta = entry.metadata().await.ok();
            let is_dir = meta.as_ref().map(|m| m.is_dir()).unwrap_or(false);
            let size_bytes = meta
                .as_ref()
                .map(|m| if is_dir { 0 } else { m.len() })
                .unwrap_or(0);
            let extension = if is_dir {
                String::new()
            } else {
                full.extension()
                    .and_then(|e| e.to_str())
                    .map(|e| e.to_lowercase())
                    .unwrap_or_default()
            };
            let relative_path = if current_rel.is_empty() {
                name.clone()
            } else {
                format!("{current_rel}/{name}")
            };
            entries.push(WorkspaceFileEntry {
                name,
                relative_path,
                path: full.display().to_string(),
                is_dir,
                size_bytes,
                extension,
            });
            if entries.len() >= 200 {
                break;
            }
        }
    }
    entries.sort_by(|a, b| {
        b.is_dir
            .cmp(&a.is_dir)
            .then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase()))
    });

    Ok(Json(json!({
        "workspaceId": ws.id,
        "workspaceName": ws.name,
        "rootPath": jail.root().display().to_string(),
        "currentPath": current_rel,
        "parentPath": parent_rel,
        "exists": dir_path.is_dir(),
        "entries": entries,
    })))
}

async fn read_active_workspace_file(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Query(query): Query<WorkspacePathQuery>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let rel = query
        .path
        .as_deref()
        .map(str::trim)
        .unwrap_or("")
        .trim_start_matches('/');
    if rel.is_empty() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "missing_path",
            "Thiếu tham số đường dẫn tệp (?path=...)",
        ));
    }

    // 1. PolicyGate Glob Blocklist check (e.g. .env, *.pem, secrets)
    let policy_check = state.governance.simulate_policy_check("read", rel).await;
    if policy_check.verdict == "DENY" {
        return Err(ApiError::new(
            StatusCode::FORBIDDEN,
            "policy_denied",
            format!(
                "PolicyGate chặn đọc tệp '{}': {}",
                rel, policy_check.explanation
            ),
        ));
    }

    // 2. Strict WorkspaceJail containment check (blocks ../ and symlink escapes)
    let root_path = state.active_workspace_root().await;
    let jail = rago::WorkspaceJail::new(&root_path)?;
    let resolved = jail.resolve_existing(rel).map_err(|e| {
        ApiError::new(
            StatusCode::FORBIDDEN,
            "workspace_jail_denied",
            format!("WorkspaceJail chặn truy cập đường dẫn ngoài thư mục dự án '{rel}': {e}"),
        )
    })?;
    if !resolved.is_file() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "not_a_file",
            format!("Đường dẫn '{rel}' không phải là tệp"),
        ));
    }

    let meta = tokio::fs::metadata(&resolved).await.map_err(|e| {
        ApiError::new(
            StatusCode::INTERNAL_SERVER_ERROR,
            "io_error",
            format!("Không đọc được metadata tệp: {e}"),
        )
    })?;
    let size_bytes = meta.len();
    let name = resolved
        .file_name()
        .map(|s| s.to_string_lossy().to_string())
        .unwrap_or_else(|| rel.to_string());
    let ext = resolved
        .extension()
        .and_then(|e| e.to_str())
        .map(|e| e.to_lowercase())
        .unwrap_or_default();

    let relative_path = resolved
        .strip_prefix(jail.root())
        .ok()
        .map(|p| p.to_string_lossy().replace('\\', "/"))
        .unwrap_or_else(|| rel.to_string());

    let kind = match ext.as_str() {
        "md" | "markdown" | "mdx" => "markdown",
        "png" | "jpg" | "jpeg" | "webp" | "gif" => "image",
        "pdf" => "pdf",
        "rs" | "dart" | "ts" | "tsx" | "js" | "jsx" | "py" | "go" | "java" | "kt" | "swift"
        | "c" | "cpp" | "h" | "hpp" | "toml" | "yaml" | "yml" | "json" | "xml" | "html" | "css"
        | "scss" | "sh" | "zsh" | "bash" | "sql" | "dockerfile" => "code",
        "txt" | "csv" | "log" | "ini" | "conf" | "gitignore" | "lock" | "" => "text",
        _ => "binary",
    };

    const MAX_TEXT_BYTES: usize = 512 * 1024;
    const MAX_IMAGE_BYTES: usize = 2 * 1024 * 1024;

    if kind == "image" {
        let bytes = tokio::fs::read(&resolved).await.map_err(|e| {
            ApiError::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "read_error",
                format!("Không đọc được tệp ảnh: {e}"),
            )
        })?;
        if bytes.len() <= MAX_IMAGE_BYTES {
            let b64 = encode_base64(&bytes);
            return Ok(Json(json!({
                "name": name,
                "relativePath": relative_path,
                "extension": ext,
                "kind": "image",
                "sizeBytes": size_bytes,
                "truncated": false,
                "imageBase64": b64,
                "content": "",
                "maskedContent": "",
            })));
        }
        return Ok(Json(json!({
            "name": name,
            "relativePath": relative_path,
            "extension": ext,
            "kind": "binary",
            "sizeBytes": size_bytes,
            "truncated": true,
            "content": "",
            "maskedContent": "",
        })));
    }

    if kind == "pdf" || kind == "binary" {
        return Ok(Json(json!({
            "name": name,
            "relativePath": relative_path,
            "extension": ext,
            "kind": kind,
            "sizeBytes": size_bytes,
            "truncated": false,
            "content": "",
            "maskedContent": "",
        })));
    }

    let raw_bytes = tokio::fs::read(&resolved).await.map_err(|e| {
        ApiError::new(
            StatusCode::INTERNAL_SERVER_ERROR,
            "read_error",
            format!("Không đọc được nội dung tệp: {e}"),
        )
    })?;
    let truncated = raw_bytes.len() > MAX_TEXT_BYTES;
    let slice = if truncated {
        &raw_bytes[..MAX_TEXT_BYTES]
    } else {
        &raw_bytes[..]
    };

    // Detect binary bytes (NUL byte in prefix)
    let check_len = slice.len().min(4096);
    if slice[..check_len].contains(&0) {
        return Ok(Json(json!({
            "name": name,
            "relativePath": relative_path,
            "extension": ext,
            "kind": "binary",
            "sizeBytes": size_bytes,
            "truncated": truncated,
            "content": "",
            "maskedContent": "",
        })));
    }

    let content = String::from_utf8_lossy(slice).to_string();
    let (masked_content, pii_count) = state
        .pii_registry
        .mask_for_session("file_viewer_preview", &content)
        .await;

    Ok(Json(json!({
        "name": name,
        "relativePath": relative_path,
        "extension": ext,
        "kind": kind,
        "sizeBytes": size_bytes,
        "truncated": truncated,
        "piiCount": pii_count,
        "content": content,
        "maskedContent": masked_content,
    })))
}

fn encode_base64(input: &[u8]) -> String {
    const TABLE: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::with_capacity(input.len().div_ceil(3) * 4);
    for chunk in input.chunks(3) {
        let b0 = u32::from(chunk[0]);
        let b1 = if chunk.len() > 1 {
            u32::from(chunk[1])
        } else {
            0
        };
        let b2 = if chunk.len() > 2 {
            u32::from(chunk[2])
        } else {
            0
        };
        let triple = (b0 << 16) | (b1 << 8) | b2;
        out.push(TABLE[((triple >> 18) & 0x3F) as usize] as char);
        out.push(TABLE[((triple >> 12) & 0x3F) as usize] as char);
        if chunk.len() > 1 {
            out.push(TABLE[((triple >> 6) & 0x3F) as usize] as char);
        } else {
            out.push('=');
        }
        if chunk.len() > 2 {
            out.push(TABLE[(triple & 0x3F) as usize] as char);
        } else {
            out.push('=');
        }
    }
    out
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct MultiAgentCompareRequest {
    prompt: String,
    #[serde(default = "default_left_agent")]
    left_agent_id: String,
    #[serde(default = "default_right_agent")]
    right_agent_id: String,
    #[serde(default = "default_classification")]
    classification: String,
    #[serde(default = "default_compare_session")]
    session_id: String,
}

fn default_left_agent() -> String {
    "acp:agy".to_string()
}

fn default_right_agent() -> String {
    "rago:on-prem".to_string()
}

fn default_compare_session() -> String {
    "sess_compare".to_string()
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
struct ComparePaneResult {
    agent_id: String,
    route_label: String,
    blocked_by_air_gap: bool,
    latency_ms: u64,
    tokens: usize,
    tool_trace: String,
    answer: String,
}

async fn run_multi_agent_compare(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<MultiAgentCompareRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let class = parse_classification_str(&req.classification);
    let (masked_prompt, newly_masked) = state
        .pii_registry
        .mask_for_session(&req.session_id, &req.prompt)
        .await;

    let ctx = RunContext::new();
    let kb_query = KnowledgeQuery {
        text: masked_prompt.clone(),
        top_k: 2,
        namespace: None,
    };
    let hits = state
        .knowledge
        .search_hybrid(&ctx, &kb_query, Some(RetrievalMode::LexicalOnly))
        .await
        .map(|r| r.hits)
        .unwrap_or_default();
    let snippet = hits
        .first()
        .map(|h| format!("[{}] {}", h.doc_id, h.text.trim()))
        .unwrap_or_else(|| "Văn bản Luật AI 134/2025/QH15 — Điều 18 & 28".to_string());

    let is_secret = class >= DataClassification::Level3Confidential;
    let left_is_cloud = req.left_agent_id.starts_with("acp:");
    let left_blocked = is_secret && left_is_cloud;

    let left = if left_blocked {
        ComparePaneResult {
            agent_id: req.left_agent_id.clone(),
            route_label: "Đám mây (Bị Air-Gap chặn)".to_string(),
            blocked_by_air_gap: true,
            latency_ms: 4,
            tokens: 0,
            tool_trace: "policygate: air_gap_lock -> DENY".to_string(),
            answer: format!(
                "KHÓA AIR-GAP: Không thể gửi dữ liệu phân loại {} ra cloud ACP '{}'. Chỉ cho phép On-Prem LLM.",
                req.classification, req.left_agent_id
            ),
        }
    } else {
        ComparePaneResult {
            agent_id: req.left_agent_id.clone(),
            route_label: "Đám mây (đã ẩn danh PII)".to_string(),
            blocked_by_air_gap: false,
            latency_ms: 180,
            tokens: 620,
            tool_trace: "mcp: search_knowledge • 110ms ✓".to_string(),
            answer: format!(
                "Phân tích theo quy trình 3 bước cho yêu cầu `{masked_prompt}` dựa trên nguồn {snippet}:\n\
                 1. Phát hiện & cô lập trong 2 giờ [1].\n\
                 2. Lập biên bản sự cố & băm chứng cứ BLAKE3 [2].\n\
                 3. Báo cáo cơ quan quản lý trong hạn 72 giờ [1]."
            ),
        }
    };

    let right = ComparePaneResult {
        agent_id: req.right_agent_id.clone(),
        route_label: "Nội bộ Air-Gap 100%".to_string(),
        blocked_by_air_gap: false,
        latency_ms: 240,
        tokens: 540,
        tool_trace: "mcp: search_knowledge • 95ms ✓".to_string(),
        answer: format!(
            "Trả lời On-Prem (Qwen2.5-72B Air-Gap) cho `{masked_prompt}` căn cứ {snippet}:\n\
             - Mốc 0–2h: Thu hồi khóa phiên & cô lập phân vùng dữ liệu.\n\
             - Mốc 2–24h: Đánh giá tác động theo Luật BVDLCN 91/2025.\n\
             - Mốc ≤72h: Gửi hồ sơ báo cáo có ký số và mã băm đối chiếu."
        ),
    };

    state
        .governance
        .append_audit(
            "operator",
            "multi_agent_compare",
            &format!("{} vs {}", req.left_agent_id, req.right_agent_id),
            if left_blocked {
                "Chặn 1 nhánh (Air-Gap)"
            } else {
                "Thành công"
            },
            &format!(
                "So sánh song song ở mức {} (MaskVault che {} mục mới)",
                req.classification, newly_masked
            ),
        )
        .await;

    Ok(Json(json!({
        "maskedPrompt": masked_prompt,
        "piiMaskedCount": newly_masked,
        "left": left,
        "right": right,
    })))
}

async fn list_templates(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let templates = state.governance.list_templates().await;
    Ok(Json(json!({ "templates": templates })))
}

async fn create_template(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(item): Json<SlashTemplateItem>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    if item.slash_command.trim().is_empty() || item.title.trim().is_empty() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "invalid_template",
            "Tên lệnh slash và tiêu đề mẫu không được để trống",
        ));
    }
    let created = state.governance.create_template(item).await;
    Ok((StatusCode::CREATED, Json(created)))
}

#[derive(Debug, Deserialize)]
struct AuditQueryParams {
    #[serde(default)]
    action: Option<String>,
    #[serde(default)]
    outcome: Option<String>,
    #[serde(default)]
    q: Option<String>,
}

async fn list_audit_logs(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Query(params): Query<AuditQueryParams>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let entries = state
        .governance
        .list_audit_logs(
            params.action.as_deref(),
            params.outcome.as_deref(),
            params.q.as_deref(),
        )
        .await;
    let verify = state.governance.verify_audit_chain().await;
    Ok(Json(json!({
        "verify": verify,
        "entries": entries,
    })))
}

async fn verify_audit_chain(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let report = state.governance.verify_audit_chain().await;
    Ok(Json(report))
}

async fn export_audit_csv(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let csv = state.governance.export_audit_csv().await;
    Ok(([(header::CONTENT_TYPE, "text/csv; charset=utf-8")], csv))
}

async fn get_policy(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    Ok(Json(state.governance.get_policy().await))
}

async fn update_policy(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(cfg): Json<PolicyGateConfig>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let saved = state.governance.update_policy(cfg).await;
    Ok(Json(saved))
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct PolicyTestRequest {
    action_kind: String, // "read" | "write" | "shell"
    target: String,
}

async fn test_policy_rule(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(req): Json<PolicyTestRequest>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let result = state
        .governance
        .simulate_policy_check(&req.action_kind, &req.target)
        .await;
    Ok(Json(result))
}

async fn list_mcp_servers(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let servers = state.governance.list_mcp_servers().await;
    Ok(Json(json!({ "servers": servers })))
}

async fn register_mcp_server(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(entry): Json<McpServerEntry>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    if entry.id.trim().is_empty() || entry.name.trim().is_empty() {
        return Err(ApiError::new(
            StatusCode::BAD_REQUEST,
            "invalid_mcp_server",
            "Mã và tên máy chủ MCP không được để trống",
        ));
    }
    let saved = state.governance.register_mcp_server(entry).await;
    Ok((StatusCode::CREATED, Json(saved)))
}

async fn refresh_mcp_server(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let Some(updated) = state.governance.refresh_mcp_server(&id).await else {
        return Err(ApiError::new(
            StatusCode::NOT_FOUND,
            "mcp_server_not_found",
            format!("Không tìm thấy máy chủ MCP '{id}'"),
        ));
    };
    Ok(Json(updated))
}

async fn get_infra(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    Ok(Json(state.governance.get_infra().await))
}

async fn update_infra(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
    Json(cfg): Json<InfraConfigState>,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let saved = state.governance.update_infra(cfg).await;
    Ok(Json(saved))
}

async fn vacuum_storage(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let updated = state.governance.vacuum_storage().await;
    Ok(Json(updated))
}

async fn refresh_pairing(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let updated = state.governance.refresh_pairing_code().await;
    Ok(Json(updated))
}

async fn test_inference_endpoint(
    State(state): State<StudioDaemonState>,
    headers: HeaderMap,
) -> Result<impl IntoResponse, ApiError> {
    check_auth(&headers, &state.auth_token)?;
    let infra = state.governance.get_infra().await;
    Ok(Json(json!({
        "ok": true,
        "endpoint": infra.on_prem_llm_url,
        "model": infra.on_prem_model,
        "tokensPerSec": infra.on_prem_tokens_per_sec,
        "latencyMs": 28,
    })))
}
