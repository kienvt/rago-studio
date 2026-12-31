//! ACP Process Manager backing Screen `01-setup-wizard` (auto-scan) and
//! Screen `17-acp-agents-manager` (CRUD, env allowlist, Test Handshake, capabilities matrix).

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::time::{Duration, Instant};

use serde::{Deserialize, Serialize};
use tokio::sync::RwLock;

use crate::acp::bridge::{AcpBridgeClient, DenyAllAcpHost};
use crate::acp::protocol::{AcpClientCapabilities, AcpFsCapabilities, AcpPeerInfo};

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpAgentConfig {
    pub id: String,
    pub display_name: String,
    pub command: String,
    #[serde(default)]
    pub args: Vec<String>,
    #[serde(default)]
    pub env_allowlist: Vec<String>,
    /// True ONLY for verified on-premise / air-gapped local agents allowed to handle SECRET data.
    #[serde(default)]
    pub on_prem_verified: bool,
    #[serde(default = "default_enabled")]
    pub enabled: bool,
    #[serde(default)]
    pub description: String,
}

fn default_enabled() -> bool {
    true
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpScanEntry {
    pub id: String,
    pub display_name: String,
    pub command: String,
    pub args: Vec<String>,
    pub detected: bool,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub resolved_path: Option<String>,
    pub on_prem_verified: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpHandshakeResult {
    pub agent_id: String,
    pub ok: bool,
    pub latency_ms: u64,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub agent_info: Option<AcpPeerInfo>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub capabilities: Option<serde_json::Value>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
    #[serde(default)]
    pub stderr_tail: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpRuntimeOptions {
    pub agent_id: String,
    pub ok: bool,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub models: Option<serde_json::Value>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub modes: Option<serde_json::Value>,
    #[serde(default)]
    pub config_options: Vec<serde_json::Value>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

pub fn default_acp_presets() -> Vec<AcpAgentConfig> {
    vec![
        AcpAgentConfig {
            id: "agy".to_string(),
            display_name: "Antigravity (agy acp)".to_string(),
            command: "agy".to_string(),
            args: vec!["acp".to_string()],
            env_allowlist: vec!["GEMINI_API_KEY".to_string(), "HTTP_PROXY".to_string()],
            on_prem_verified: false,
            enabled: true,
            description: "Google Antigravity Coding & Task Agent qua chuẩn ACP".to_string(),
        },
        AcpAgentConfig {
            id: "claude-agent-acp".to_string(),
            display_name: "Claude Agent (claude-agent-acp)".to_string(),
            command: "claude-agent-acp".to_string(),
            args: vec![],
            env_allowlist: vec!["ANTHROPIC_API_KEY".to_string()],
            on_prem_verified: false,
            enabled: true,
            description: "Claude Code ACP adapter hỗ trợ phân tích & sửa mã nguồn".to_string(),
        },
        AcpAgentConfig {
            id: "pi-acp".to_string(),
            display_name: "Pi Coding Agent (pi-acp)".to_string(),
            command: "pi-acp".to_string(),
            args: vec![],
            env_allowlist: vec![
                "OPENAI_API_KEY".to_string(),
                "ANTHROPIC_API_KEY".to_string(),
            ],
            on_prem_verified: false,
            enabled: true,
            description: "Pi Agent qua cầu nối ACP cho tác vụ kỹ thuật gọn nhẹ".to_string(),
        },
        AcpAgentConfig {
            id: "codex-acp".to_string(),
            display_name: "Codex ACP (codex-acp)".to_string(),
            command: "codex-acp".to_string(),
            args: vec![],
            env_allowlist: vec!["OPENAI_API_KEY".to_string()],
            on_prem_verified: false,
            enabled: false,
            description: "OpenAI Codex CLI adapter qua ACP".to_string(),
        },
        AcpAgentConfig {
            id: "gemini".to_string(),
            display_name: "Gemini CLI (--experimental-acp)".to_string(),
            command: "gemini".to_string(),
            args: vec!["--experimental-acp".to_string()],
            env_allowlist: vec!["GEMINI_API_KEY".to_string()],
            on_prem_verified: false,
            enabled: false,
            description: "Gemini CLI chế độ ACP".to_string(),
        },
    ]
}

#[derive(Clone)]
pub struct AcpProcessManager {
    configs: Arc<RwLock<BTreeMap<String, AcpAgentConfig>>>,
    active_clients: Arc<RwLock<BTreeMap<String, Arc<AcpBridgeClient>>>>,
    options_cache: Arc<RwLock<BTreeMap<String, AcpRuntimeOptions>>>,
}

impl Default for AcpProcessManager {
    fn default() -> Self {
        Self::new()
    }
}

impl AcpProcessManager {
    pub fn new() -> Self {
        let mut map = BTreeMap::new();
        for preset in default_acp_presets() {
            map.insert(preset.id.clone(), preset);
        }
        Self {
            configs: Arc::new(RwLock::new(map)),
            active_clients: Arc::new(RwLock::new(BTreeMap::new())),
            options_cache: Arc::new(RwLock::new(BTreeMap::new())),
        }
    }

    pub async fn list_configs(&self) -> Vec<AcpAgentConfig> {
        self.configs.read().await.values().cloned().collect()
    }

    pub async fn get_config(&self, id: &str) -> Option<AcpAgentConfig> {
        self.configs.read().await.get(id).cloned()
    }

    pub async fn upsert_config(&self, cfg: AcpAgentConfig) -> AcpAgentConfig {
        self.configs
            .write()
            .await
            .insert(cfg.id.clone(), cfg.clone());
        cfg
    }

    pub async fn delete_config(&self, id: &str) -> bool {
        self.configs.write().await.remove(id).is_some()
    }

    pub async fn register_active(&self, session_key: String, client: Arc<AcpBridgeClient>) {
        self.active_clients
            .write()
            .await
            .insert(session_key, client);
    }

    pub async fn unregister_active(&self, session_key: &str) {
        self.active_clients.write().await.remove(session_key);
    }

    /// Terminates ALL active ACP subprocess groups immediately (Remote Kill Switch).
    pub async fn kill_all_active(&self) -> usize {
        let clients: Vec<Arc<AcpBridgeClient>> = {
            let mut guard = self.active_clients.write().await;
            let vals: Vec<_> = guard.values().cloned().collect();
            guard.clear();
            vals
        };
        let count = clients.len();
        for client in clients {
            client.terminate().await;
        }
        count
    }

    /// Safely scans `$PATH` (no shell execution) for configured ACP agent executables.
    pub async fn scan_installed(&self) -> Vec<AcpScanEntry> {
        let configs = self.list_configs().await;
        configs
            .into_iter()
            .map(|cfg| {
                let resolved = resolve_executable_in_path(&cfg.command);
                AcpScanEntry {
                    id: cfg.id,
                    display_name: cfg.display_name,
                    command: cfg.command,
                    args: cfg.args,
                    detected: resolved.is_some(),
                    resolved_path: resolved.map(|p| p.display().to_string()),
                    on_prem_verified: cfg.on_prem_verified,
                }
            })
            .collect()
    }

    /// Performs a real `initialize` handshake against an ACP agent and captures diagnostics.
    pub async fn test_handshake(&self, id: &str, timeout: Duration) -> AcpHandshakeResult {
        let Some(cfg) = self.get_config(id).await else {
            return AcpHandshakeResult {
                agent_id: id.to_string(),
                ok: false,
                latency_ms: 0,
                agent_info: None,
                capabilities: None,
                error: Some(format!("Không tìm thấy cấu hình ACP agent '{id}'")),
                stderr_tail: Vec::new(),
            };
        };

        let start = Instant::now();
        let host = Arc::new(DenyAllAcpHost);
        let client = match AcpBridgeClient::spawn_process(
            &cfg.command,
            &cfg.args,
            &cfg.env_allowlist,
            None,
            host,
        ) {
            Ok(c) => c,
            Err(e) => {
                return AcpHandshakeResult {
                    agent_id: id.to_string(),
                    ok: false,
                    latency_ms: start.elapsed().as_millis() as u64,
                    agent_info: None,
                    capabilities: None,
                    error: Some(e.to_string()),
                    stderr_tail: Vec::new(),
                };
            }
        };

        let caps = AcpClientCapabilities {
            fs: AcpFsCapabilities {
                read_text_file: true,
                write_text_file: true,
            },
            terminal: true,
        };

        let outcome = tokio::time::timeout(timeout, client.initialize(caps)).await;
        let latency_ms = start.elapsed().as_millis() as u64;
        let stderr_tail = client.stderr_tail(32).await;
        client.terminate().await;

        match outcome {
            Ok(Ok(init)) => AcpHandshakeResult {
                agent_id: id.to_string(),
                ok: true,
                latency_ms,
                agent_info: Some(init.agent_info),
                capabilities: Some(init.agent_capabilities),
                error: None,
                stderr_tail,
            },
            Ok(Err(e)) => AcpHandshakeResult {
                agent_id: id.to_string(),
                ok: false,
                latency_ms,
                agent_info: None,
                capabilities: None,
                error: Some(e.to_string()),
                stderr_tail,
            },
            Err(_) => AcpHandshakeResult {
                agent_id: id.to_string(),
                ok: false,
                latency_ms,
                agent_info: None,
                capabilities: None,
                error: Some(format!(
                    "Hết thời gian chờ handshake ACP sau {}ms",
                    timeout.as_millis()
                )),
                stderr_tail,
            },
        }
    }

    /// Queries an ACP agent's live `models`, `modes`, and `configOptions` via `initialize` + `session/new`
    /// and caches the result for fast UI switching.
    pub async fn inspect_runtime_options(
        &self,
        id: &str,
        cwd: &Path,
        force_refresh: bool,
        timeout: Duration,
    ) -> AcpRuntimeOptions {
        if !force_refresh
            && let Some(cached) = self.options_cache.read().await.get(id).cloned()
            && cached.ok
        {
            return cached;
        }

        let Some(cfg) = self.get_config(id).await else {
            return AcpRuntimeOptions {
                agent_id: id.to_string(),
                ok: false,
                models: None,
                modes: None,
                config_options: Vec::new(),
                error: Some(format!("Không tìm thấy cấu hình ACP agent '{id}'")),
            };
        };

        let host = Arc::new(DenyAllAcpHost);
        let cwd_str = cwd.display().to_string();
        let client = match AcpBridgeClient::spawn_process(
            &cfg.command,
            &cfg.args,
            &cfg.env_allowlist,
            Some(&cwd_str),
            host,
        ) {
            Ok(c) => c,
            Err(e) => {
                return AcpRuntimeOptions {
                    agent_id: id.to_string(),
                    ok: false,
                    models: None,
                    modes: None,
                    config_options: Vec::new(),
                    error: Some(e.to_string()),
                };
            }
        };

        let caps = AcpClientCapabilities {
            fs: AcpFsCapabilities {
                read_text_file: true,
                write_text_file: true,
            },
            terminal: true,
        };

        let probe_res = tokio::time::timeout(timeout, async {
            client.initialize(caps).await?;
            client.session_new(&cwd_str, Vec::new()).await
        })
        .await;
        client.terminate().await;

        let out = match probe_res {
            Ok(Ok(sess)) => AcpRuntimeOptions {
                agent_id: id.to_string(),
                ok: true,
                models: sess.models,
                modes: sess.modes,
                config_options: sess.config_options,
                error: None,
            },
            Ok(Err(e)) => AcpRuntimeOptions {
                agent_id: id.to_string(),
                ok: false,
                models: None,
                modes: None,
                config_options: Vec::new(),
                error: Some(e.to_string()),
            },
            Err(_) => AcpRuntimeOptions {
                agent_id: id.to_string(),
                ok: false,
                models: None,
                modes: None,
                config_options: Vec::new(),
                error: Some("Hết thời gian truy vấn danh sách model/mode từ ACP agent".to_string()),
            },
        };

        if out.ok {
            self.options_cache
                .write()
                .await
                .insert(id.to_string(), out.clone());
        }
        out
    }
}

fn resolve_executable_in_path(program: &str) -> Option<PathBuf> {
    let candidate = Path::new(program);
    if candidate.is_absolute() || program.contains(std::path::MAIN_SEPARATOR) {
        return is_executable_file(candidate).then(|| candidate.to_path_buf());
    }
    let path_var = std::env::var_os("PATH")?;
    for dir in std::env::split_paths(&path_var) {
        let full = dir.join(program);
        if is_executable_file(&full) {
            return Some(full);
        }
    }
    None
}

fn is_executable_file(path: &Path) -> bool {
    if !path.is_file() {
        return false;
    }
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        std::fs::metadata(path)
            .map(|m| m.permissions().mode() & 0o111 != 0)
            .unwrap_or(false)
    }
    #[cfg(not(unix))]
    {
        true
    }
}
