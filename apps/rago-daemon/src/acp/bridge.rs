//! Full bidirectional ACP JSON-RPC 2.0 client bridge with:
//! - Strict `env_clear()` + allowlist
//! - Bounded `stderr` capture ring buffer for Test Handshake / Diagnostics
//! - Dedicated Unix process group (`setpgid`) + `kill_process_group()` (`killpg`)
//! - Full Agent -> Client RPC handlers: `session/request_permission`, `fs/read_text_file`,
//!   `fs/write_text_file`, `terminal/create`, `terminal/output`, `terminal/wait_for_exit`,
//!   `terminal/kill`, `terminal/release`.

use std::collections::{HashMap, VecDeque};
use std::process::Stdio;
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};

use async_trait::async_trait;
use rago::{RagoError, RunEvent};
use serde_json::{Value, json};
use tokio::io::{AsyncBufRead, AsyncBufReadExt, AsyncWrite, AsyncWriteExt, BufReader};
use tokio::process::{Child, Command};
use tokio::sync::{Mutex, mpsc, oneshot};
use tokio_util::sync::CancellationToken;

use crate::acp::protocol::{
    ACP_PROTOCOL_VERSION, AcpAvailableCommand, AcpClientCapabilities, AcpContentBlock,
    AcpInitializeParams, AcpInitializeResult, AcpMcpServerSpec, AcpPeerInfo, AcpPlanEntry,
    AcpRequestPermissionParams, AcpSessionNewParams, AcpSessionNewResult, AcpSessionPromptParams,
    AcpSessionPromptResult, AcpSessionSetModeParams, AcpSessionUpdate, AcpSessionUpdateParams,
    FsReadTextFileParams, FsReadTextFileResult, FsWriteTextFileParams, FsWriteTextFileResult,
    TerminalCreateParams, TerminalCreateResult, TerminalExitStatus, TerminalOutputParams,
    TerminalOutputResult, TerminalRefParams,
};

const MAX_STDERR_LINES: usize = 256;

#[derive(Debug, Clone)]
pub enum AcpHostPermissionDecision {
    Selected {
        option_id: String,
        legacy_outcome: String,
    },
    Cancelled,
}

#[derive(Debug, Clone)]
pub enum AcpSessionEvent {
    Run(RunEvent),
    Plan { entries: Vec<AcpPlanEntry> },
    AvailableCommands { commands: Vec<AcpAvailableCommand> },
    CurrentMode { mode_id: String },
}

#[async_trait]
pub trait AcpClientHost: Send + Sync {
    async fn request_permission(
        &self,
        req: &AcpRequestPermissionParams,
    ) -> AcpHostPermissionDecision;

    async fn read_text_file(&self, req: &FsReadTextFileParams) -> Result<String, RagoError>;

    async fn write_text_file(&self, req: &FsWriteTextFileParams) -> Result<(), RagoError>;

    async fn terminal_create(&self, req: &TerminalCreateParams) -> Result<String, RagoError>;

    async fn terminal_output(
        &self,
        req: &TerminalOutputParams,
    ) -> Result<TerminalOutputResult, RagoError>;

    async fn terminal_wait_for_exit(
        &self,
        req: &TerminalRefParams,
    ) -> Result<TerminalExitStatus, RagoError>;

    async fn terminal_kill(&self, req: &TerminalRefParams) -> Result<(), RagoError>;

    async fn terminal_release(&self, req: &TerminalRefParams) -> Result<(), RagoError>;
}

/// Fail-closed minimal host used for handshake probes (`17-acp-agents-manager`).
#[derive(Debug, Default, Clone, Copy)]
pub struct DenyAllAcpHost;

#[async_trait]
impl AcpClientHost for DenyAllAcpHost {
    async fn request_permission(
        &self,
        _req: &AcpRequestPermissionParams,
    ) -> AcpHostPermissionDecision {
        AcpHostPermissionDecision::Cancelled
    }

    async fn read_text_file(&self, _req: &FsReadTextFileParams) -> Result<String, RagoError> {
        Err(RagoError::PolicyDenied(
            "fs/read_text_file disabled in probe mode".to_string(),
        ))
    }

    async fn write_text_file(&self, _req: &FsWriteTextFileParams) -> Result<(), RagoError> {
        Err(RagoError::PolicyDenied(
            "fs/write_text_file disabled in probe mode".to_string(),
        ))
    }

    async fn terminal_create(&self, _req: &TerminalCreateParams) -> Result<String, RagoError> {
        Err(RagoError::PolicyDenied(
            "terminal/create disabled in probe mode".to_string(),
        ))
    }

    async fn terminal_output(
        &self,
        _req: &TerminalOutputParams,
    ) -> Result<TerminalOutputResult, RagoError> {
        Err(RagoError::PolicyDenied(
            "terminal/output disabled in probe mode".to_string(),
        ))
    }

    async fn terminal_wait_for_exit(
        &self,
        _req: &TerminalRefParams,
    ) -> Result<TerminalExitStatus, RagoError> {
        Err(RagoError::PolicyDenied(
            "terminal/wait_for_exit disabled in probe mode".to_string(),
        ))
    }

    async fn terminal_kill(&self, _req: &TerminalRefParams) -> Result<(), RagoError> {
        Ok(())
    }

    async fn terminal_release(&self, _req: &TerminalRefParams) -> Result<(), RagoError> {
        Ok(())
    }
}

type PendingRpcMap = Arc<Mutex<HashMap<u64, oneshot::Sender<Result<Value, RagoError>>>>>;

pub struct AcpBridgeClient {
    out_tx: mpsc::Sender<String>,
    pending: PendingRpcMap,
    subscribers: Arc<Mutex<HashMap<String, mpsc::Sender<AcpSessionEvent>>>>,
    stderr_lines: Arc<Mutex<VecDeque<String>>>,
    next_id: AtomicU64,
    shutdown: CancellationToken,
    child: Option<Mutex<Child>>,
    child_pid: Option<u32>,
}

impl Drop for AcpBridgeClient {
    fn drop(&mut self) {
        self.shutdown.cancel();
        if let Some(pid) = self.child_pid {
            kill_process_group_pid(pid);
        }
    }
}

impl AcpBridgeClient {
    pub fn spawn_process(
        program: &str,
        args: &[String],
        env_allowlist: &[String],
        cwd: Option<&str>,
        host: Arc<dyn AcpClientHost>,
    ) -> Result<Self, RagoError> {
        let mut cmd = Command::new(program);
        cmd.args(args)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .kill_on_drop(true)
            .env_clear();

        if let Some(dir) = cwd
            && !dir.is_empty()
        {
            cmd.current_dir(dir);
        }

        for key in ["PATH", "HOME", "LANG", "LC_ALL", "TERM", "USER"] {
            if let Ok(val) = std::env::var(key) {
                cmd.env(key, val);
            }
        }
        for key in env_allowlist {
            if let Ok(val) = std::env::var(key) {
                cmd.env(key, val);
            }
        }

        configure_process_group(&mut cmd);

        let mut child = cmd.spawn().map_err(|e| {
            RagoError::Internal(format!("không thể khởi chạy ACP agent '{program}': {e}"))
        })?;
        let child_pid = child.id();

        let stdin = child
            .stdin
            .take()
            .ok_or_else(|| RagoError::Internal("ACP child stdin unavailable".to_string()))?;
        let stdout = child
            .stdout
            .take()
            .ok_or_else(|| RagoError::Internal("ACP child stdout unavailable".to_string()))?;
        let stderr = child.stderr.take();

        let mut client = Self::from_io(BufReader::new(stdout), stdin, host);
        client.child_pid = child_pid;
        client.child = Some(Mutex::new(child));

        if let Some(err_stream) = stderr {
            let buf = Arc::clone(&client.stderr_lines);
            let shutdown = client.shutdown.clone();
            tokio::spawn(async move {
                let mut reader = BufReader::new(err_stream);
                let mut line = String::new();
                loop {
                    line.clear();
                    let read = tokio::select! {
                        _ = shutdown.cancelled() => break,
                        res = reader.read_line(&mut line) => res,
                    };
                    match read {
                        Ok(0) | Err(_) => break,
                        Ok(_) => {
                            let trimmed = line.trim_end().to_string();
                            if !trimmed.is_empty() {
                                let mut guard = buf.lock().await;
                                if guard.len() >= MAX_STDERR_LINES {
                                    guard.pop_front();
                                }
                                guard.push_back(trimmed);
                            }
                        }
                    }
                }
            });
        }

        Ok(client)
    }

    pub fn from_io<R, W>(reader: R, mut writer: W, host: Arc<dyn AcpClientHost>) -> Self
    where
        R: AsyncBufRead + Unpin + Send + 'static,
        W: AsyncWrite + Unpin + Send + 'static,
    {
        let (out_tx, mut out_rx) = mpsc::channel::<String>(256);
        let pending: PendingRpcMap = Arc::new(Mutex::new(HashMap::new()));
        let subscribers: Arc<Mutex<HashMap<String, mpsc::Sender<AcpSessionEvent>>>> =
            Arc::new(Mutex::new(HashMap::new()));
        let stderr_lines = Arc::new(Mutex::new(VecDeque::with_capacity(MAX_STDERR_LINES)));
        let shutdown = CancellationToken::new();

        // Writer pump
        let writer_shutdown = shutdown.clone();
        tokio::spawn(async move {
            loop {
                let maybe_line = tokio::select! {
                    _ = writer_shutdown.cancelled() => break,
                    item = out_rx.recv() => item,
                };
                let Some(mut line) = maybe_line else {
                    break;
                };
                if !line.ends_with('\n') {
                    line.push('\n');
                }
                if writer.write_all(line.as_bytes()).await.is_err() {
                    break;
                }
                if writer.flush().await.is_err() {
                    break;
                }
            }
        });

        // Reader dispatcher
        let pending_bg = Arc::clone(&pending);
        let subs_bg = Arc::clone(&subscribers);
        let out_tx_bg = out_tx.clone();
        let reader_shutdown = shutdown.clone();
        tokio::spawn(async move {
            let mut reader = reader;
            let mut line = String::new();
            loop {
                line.clear();
                let read_res = tokio::select! {
                    _ = reader_shutdown.cancelled() => break,
                    res = reader.read_line(&mut line) => res,
                };
                let Ok(n) = read_res else {
                    break;
                };
                if n == 0 {
                    break;
                }
                let trimmed = line.trim();
                if trimmed.is_empty() {
                    continue;
                }
                let Ok(val) = serde_json::from_str::<Value>(trimmed) else {
                    continue;
                };

                if let Some(method) = val.get("method").and_then(Value::as_str) {
                    if method == "session/update" {
                        if let Some(params) = val.get("params").cloned()
                            && let Ok(upd) =
                                serde_json::from_value::<AcpSessionUpdateParams>(params)
                            && let Some(evt) = map_update_to_event(upd.update)
                        {
                            let tx_opt = subs_bg.lock().await.get(&upd.session_id).cloned();
                            if let Some(tx) = tx_opt {
                                let _ = tx.send(evt).await;
                            }
                        }
                        continue;
                    }

                    // Agent -> Client RPC calls must be spawned so HITL waits do NOT block
                    // concurrent `session/update` notifications or other RPC responses!
                    let method_owned = method.to_string();
                    let req_id = val.get("id").cloned().unwrap_or(Value::Null);
                    let params = val.get("params").cloned().unwrap_or(Value::Null);
                    let host_clone = Arc::clone(&host);
                    let out_clone = out_tx_bg.clone();
                    tokio::spawn(async move {
                        let response =
                            dispatch_agent_rpc(&method_owned, req_id, params, host_clone).await;
                        if let Ok(raw) = serde_json::to_string(&response) {
                            let _ = out_clone.send(raw).await;
                        }
                    });
                } else if let Some(id_num) = val.get("id").and_then(Value::as_u64) {
                    let tx_opt = pending_bg.lock().await.remove(&id_num);
                    if let Some(tx) = tx_opt {
                        if let Some(err) = val.get("error") {
                            let msg = err
                                .get("message")
                                .and_then(Value::as_str)
                                .unwrap_or("ACP peer returned JSON-RPC error");
                            let _ = tx.send(Err(RagoError::Internal(msg.to_string())));
                        } else {
                            let result = val.get("result").cloned().unwrap_or(Value::Null);
                            let _ = tx.send(Ok(result));
                        }
                    }
                }
            }
        });

        Self {
            out_tx,
            pending,
            subscribers,
            stderr_lines,
            next_id: AtomicU64::new(1),
            shutdown,
            child: None,
            child_pid: None,
        }
    }

    pub async fn stderr_tail(&self, max_lines: usize) -> Vec<String> {
        let guard = self.stderr_lines.lock().await;
        let skip = guard.len().saturating_sub(max_lines);
        guard.iter().skip(skip).cloned().collect()
    }

    pub async fn terminate(&self) {
        self.shutdown.cancel();
        if let Some(pid) = self.child_pid {
            kill_process_group_pid(pid);
        }
        if let Some(child_lock) = &self.child {
            let mut guard = child_lock.lock().await;
            let _ = guard.kill().await;
        }
    }

    async fn rpc_call(&self, method: &str, params: Value) -> Result<Value, RagoError> {
        let id = self.next_id.fetch_add(1, Ordering::SeqCst);
        let (tx, rx) = oneshot::channel();
        self.pending.lock().await.insert(id, tx);

        let payload = serde_json::to_string(&json!({
            "jsonrpc": "2.0",
            "id": id,
            "method": method,
            "params": params,
        }))?;
        self.out_tx
            .send(payload)
            .await
            .map_err(|_| RagoError::Internal("ACP transport closed".to_string()))?;

        rx.await.map_err(|_| {
            RagoError::Internal("ACP peer disconnected before responding".to_string())
        })?
    }

    pub async fn initialize(
        &self,
        capabilities: AcpClientCapabilities,
    ) -> Result<AcpInitializeResult, RagoError> {
        let raw = self
            .rpc_call(
                "initialize",
                serde_json::to_value(AcpInitializeParams {
                    protocol_version: ACP_PROTOCOL_VERSION,
                    client_capabilities: capabilities,
                    client_info: Some(AcpPeerInfo {
                        name: "rago-studio-daemon".to_string(),
                        version: env!("CARGO_PKG_VERSION").to_string(),
                        title: Some("RAGO Studio".to_string()),
                    }),
                })?,
            )
            .await?;
        serde_json::from_value(raw).map_err(RagoError::from)
    }

    pub async fn session_new(
        &self,
        cwd: impl Into<String>,
        mcp_servers: Vec<AcpMcpServerSpec>,
    ) -> Result<AcpSessionNewResult, RagoError> {
        let raw = self
            .rpc_call(
                "session/new",
                serde_json::to_value(AcpSessionNewParams {
                    cwd: cwd.into(),
                    mcp_servers,
                })?,
            )
            .await?;
        serde_json::from_value(raw).map_err(RagoError::from)
    }

    pub async fn session_set_mode(&self, session_id: &str, mode_id: &str) -> Result<(), RagoError> {
        let _ = self
            .rpc_call(
                "session/set_mode",
                serde_json::to_value(AcpSessionSetModeParams {
                    session_id: session_id.to_string(),
                    mode_id: mode_id.to_string(),
                })?,
            )
            .await?;
        Ok(())
    }

    pub async fn session_set_config_option(
        &self,
        session_id: &str,
        config_id: &str,
        value: &str,
    ) -> Result<Value, RagoError> {
        self.rpc_call(
            "session/set_config_option",
            json!({
                "sessionId": session_id,
                "configId": config_id,
                "value": value,
            }),
        )
        .await
    }

    pub async fn subscribe_session(&self, session_id: &str) -> mpsc::Receiver<AcpSessionEvent> {
        let (tx, rx) = mpsc::channel(256);
        self.subscribers
            .lock()
            .await
            .insert(session_id.to_string(), tx);
        rx
    }

    pub async fn unsubscribe_session(&self, session_id: &str) {
        self.subscribers.lock().await.remove(session_id);
    }

    pub async fn session_prompt(
        &self,
        session_id: &str,
        prompt: Vec<AcpContentBlock>,
    ) -> Result<AcpSessionPromptResult, RagoError> {
        let raw = self
            .rpc_call(
                "session/prompt",
                serde_json::to_value(AcpSessionPromptParams {
                    session_id: session_id.to_string(),
                    prompt,
                })?,
            )
            .await?;
        serde_json::from_value(raw).map_err(RagoError::from)
    }

    pub async fn session_cancel(&self, session_id: &str) -> Result<(), RagoError> {
        let _ = self
            .rpc_call("session/cancel", json!({ "sessionId": session_id }))
            .await?;
        Ok(())
    }
}

async fn dispatch_agent_rpc(
    method: &str,
    req_id: Value,
    params: Value,
    host: Arc<dyn AcpClientHost>,
) -> Value {
    match method {
        "session/request_permission" => {
            let parsed = serde_json::from_value::<AcpRequestPermissionParams>(params);
            match parsed {
                Ok(req) => {
                    let has_spec_options = !req.options.is_empty();
                    let decision = host.request_permission(&req).await;
                    let result = match (decision, has_spec_options) {
                        (AcpHostPermissionDecision::Selected { option_id, .. }, true) => json!({
                            "outcome": {
                                "outcome": "selected",
                                "optionId": option_id,
                            }
                        }),
                        (AcpHostPermissionDecision::Cancelled, true) => json!({
                            "outcome": {
                                "outcome": "cancelled",
                            }
                        }),
                        (AcpHostPermissionDecision::Selected { legacy_outcome, .. }, false) => {
                            json!({
                                "outcome": legacy_outcome,
                            })
                        }
                        (AcpHostPermissionDecision::Cancelled, false) => json!({
                            "outcome": "cancelled",
                        }),
                    };
                    json!({ "jsonrpc": "2.0", "id": req_id, "result": result })
                }
                Err(e) => rpc_error(req_id, -32602, &format!("invalid permission params: {e}")),
            }
        }
        "fs/read_text_file" => match serde_json::from_value::<FsReadTextFileParams>(params) {
            Ok(req) => match host.read_text_file(&req).await {
                Ok(content) => {
                    json!({ "jsonrpc": "2.0", "id": req_id, "result": FsReadTextFileResult { content } })
                }
                Err(e) => rpc_error(req_id, -32001, &e.to_string()),
            },
            Err(e) => rpc_error(req_id, -32602, &format!("invalid fs/read_text_file: {e}")),
        },
        "fs/write_text_file" => match serde_json::from_value::<FsWriteTextFileParams>(params) {
            Ok(req) => match host.write_text_file(&req).await {
                Ok(()) => {
                    json!({ "jsonrpc": "2.0", "id": req_id, "result": FsWriteTextFileResult {} })
                }
                Err(e) => rpc_error(req_id, -32001, &e.to_string()),
            },
            Err(e) => rpc_error(req_id, -32602, &format!("invalid fs/write_text_file: {e}")),
        },
        "terminal/create" => match serde_json::from_value::<TerminalCreateParams>(params) {
            Ok(req) => match host.terminal_create(&req).await {
                Ok(terminal_id) => {
                    json!({ "jsonrpc": "2.0", "id": req_id, "result": TerminalCreateResult { terminal_id } })
                }
                Err(e) => rpc_error(req_id, -32001, &e.to_string()),
            },
            Err(e) => rpc_error(req_id, -32602, &format!("invalid terminal/create: {e}")),
        },
        "terminal/output" => match serde_json::from_value::<TerminalOutputParams>(params) {
            Ok(req) => match host.terminal_output(&req).await {
                Ok(res) => json!({ "jsonrpc": "2.0", "id": req_id, "result": res }),
                Err(e) => rpc_error(req_id, -32001, &e.to_string()),
            },
            Err(e) => rpc_error(req_id, -32602, &format!("invalid terminal/output: {e}")),
        },
        "terminal/wait_for_exit" => match serde_json::from_value::<TerminalRefParams>(params) {
            Ok(req) => match host.terminal_wait_for_exit(&req).await {
                Ok(status) => json!({ "jsonrpc": "2.0", "id": req_id, "result": status }),
                Err(e) => rpc_error(req_id, -32001, &e.to_string()),
            },
            Err(e) => rpc_error(
                req_id,
                -32602,
                &format!("invalid terminal/wait_for_exit: {e}"),
            ),
        },
        "terminal/kill" => match serde_json::from_value::<TerminalRefParams>(params) {
            Ok(req) => match host.terminal_kill(&req).await {
                Ok(()) => json!({ "jsonrpc": "2.0", "id": req_id, "result": {} }),
                Err(e) => rpc_error(req_id, -32001, &e.to_string()),
            },
            Err(e) => rpc_error(req_id, -32602, &format!("invalid terminal/kill: {e}")),
        },
        "terminal/release" => match serde_json::from_value::<TerminalRefParams>(params) {
            Ok(req) => match host.terminal_release(&req).await {
                Ok(()) => json!({ "jsonrpc": "2.0", "id": req_id, "result": {} }),
                Err(e) => rpc_error(req_id, -32001, &e.to_string()),
            },
            Err(e) => rpc_error(req_id, -32602, &format!("invalid terminal/release: {e}")),
        },
        other => rpc_error(req_id, -32601, &format!("method not supported: {other}")),
    }
}

fn rpc_error(req_id: Value, code: i32, message: &str) -> Value {
    json!({
        "jsonrpc": "2.0",
        "id": req_id,
        "error": {
            "code": code,
            "message": message,
        }
    })
}

fn map_update_to_event(update: AcpSessionUpdate) -> Option<AcpSessionEvent> {
    match update {
        AcpSessionUpdate::AgentThoughtChunk { text, content } => {
            AcpSessionUpdate::extract_chunk_text(&text, &content)
                .map(|t| AcpSessionEvent::Run(RunEvent::ThinkingDelta { text: t }))
        }
        AcpSessionUpdate::AgentMessageChunk { text, content } => {
            AcpSessionUpdate::extract_chunk_text(&text, &content)
                .map(|t| AcpSessionEvent::Run(RunEvent::TextDelta { text: t }))
        }
        AcpSessionUpdate::ToolCall {
            tool_call_id,
            title,
            arguments,
            raw_input,
            ..
        } => {
            let args = if !raw_input.is_null() {
                raw_input
            } else {
                arguments
            };
            Some(AcpSessionEvent::Run(RunEvent::ToolCallRequested {
                call_id: tool_call_id,
                tool_name: title,
                args_redacted: args,
            }))
        }
        AcpSessionUpdate::ToolCallUpdate {
            tool_call_id,
            status,
            output,
            raw_output,
        } => {
            let rendered_output = output.or_else(|| raw_output.map(|v| v.to_string()));
            Some(AcpSessionEvent::Run(RunEvent::ToolCallCompleted {
                call_id: tool_call_id,
                tool_name: String::new(),
                is_error: status.eq_ignore_ascii_case("failed")
                    || status.eq_ignore_ascii_case("error"),
                duration_ms: 0,
                output: rendered_output,
            }))
        }
        AcpSessionUpdate::Plan { entries } => Some(AcpSessionEvent::Plan {
            entries: AcpSessionUpdate::parse_plan_entries(&entries),
        }),
        AcpSessionUpdate::AvailableCommandsUpdate { available_commands } => {
            Some(AcpSessionEvent::AvailableCommands {
                commands: available_commands,
            })
        }
        AcpSessionUpdate::CurrentModeUpdate { current_mode_id } => {
            Some(AcpSessionEvent::CurrentMode {
                mode_id: current_mode_id,
            })
        }
        AcpSessionUpdate::Unknown => None,
    }
}

#[cfg(unix)]
fn configure_process_group(cmd: &mut Command) {
    // SAFETY: `setpgid(0, 0)` is async-signal-safe and isolates the spawned ACP agent and
    // any grandchildren into their own process group so `killpg` can terminate them cleanly.
    unsafe {
        cmd.pre_exec(|| {
            if libc::setpgid(0, 0) != 0 {
                return Err(std::io::Error::last_os_error());
            }
            Ok(())
        });
    }
}

#[cfg(not(unix))]
fn configure_process_group(_cmd: &mut Command) {}

#[cfg(unix)]
fn kill_process_group_pid(pid: u32) {
    if let Ok(pgid) = i32::try_from(pid)
        && pgid > 1
    {
        // SAFETY: sends SIGKILL to the isolated child process group created via `setpgid(0, 0)`.
        unsafe {
            let _ = libc::killpg(pgid, libc::SIGKILL);
        }
    }
}

#[cfg(not(unix))]
fn kill_process_group_pid(_pid: u32) {}
