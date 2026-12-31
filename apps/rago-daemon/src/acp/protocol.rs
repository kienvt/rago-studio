//! Wire-compatible ACP v1 JSON-RPC 2.0 types covering both official ACP CLI agents
//! (`agy acp`, `claude-agent-acp`, `pi-acp`, `codex-acp`) and `rago-acp` servers.

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};
use serde_json::Value;

pub const ACP_PROTOCOL_VERSION: u32 = 1;

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpFsCapabilities {
    #[serde(default)]
    pub read_text_file: bool,
    #[serde(default)]
    pub write_text_file: bool,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpClientCapabilities {
    #[serde(default)]
    pub fs: AcpFsCapabilities,
    #[serde(default)]
    pub terminal: bool,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpInitializeParams {
    pub protocol_version: u32,
    #[serde(default)]
    pub client_capabilities: AcpClientCapabilities,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub client_info: Option<AcpPeerInfo>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpPeerInfo {
    #[serde(default)]
    pub name: String,
    #[serde(default)]
    pub version: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub title: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpInitializeResult {
    #[serde(default)]
    pub protocol_version: Value,
    #[serde(default)]
    pub agent_info: AcpPeerInfo,
    #[serde(default)]
    pub agent_capabilities: Value,
    #[serde(default)]
    pub auth_methods: Vec<Value>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpMcpEnvVar {
    pub name: String,
    pub value: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpMcpServerSpec {
    pub name: String,
    pub command: String,
    #[serde(default)]
    pub args: Vec<String>,
    #[serde(default)]
    pub env: Vec<AcpMcpEnvVar>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpSessionNewParams {
    pub cwd: String,
    #[serde(default)]
    pub mcp_servers: Vec<AcpMcpServerSpec>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpSessionNewResult {
    pub session_id: String,
    #[serde(default)]
    pub modes: Option<Value>,
    #[serde(default)]
    pub models: Option<Value>,
    #[serde(default)]
    pub config_options: Vec<Value>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpSessionSetModeParams {
    pub session_id: String,
    pub mode_id: String,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum AcpContentBlock {
    Text {
        text: String,
    },
    Image {
        data: String,
        #[serde(rename = "mimeType")]
        mime_type: String,
    },
    Resource {
        uri: String,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        text: Option<String>,
    },
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpSessionPromptParams {
    pub session_id: String,
    pub prompt: Vec<AcpContentBlock>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpSessionPromptResult {
    #[serde(default = "default_stop_reason")]
    pub stop_reason: String,
}

fn default_stop_reason() -> String {
    "end_turn".to_string()
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpPlanEntry {
    #[serde(alias = "text", alias = "title", default)]
    pub content: String,
    #[serde(default = "default_plan_status")]
    pub status: String,
    #[serde(default)]
    pub priority: Option<String>,
}

fn default_plan_status() -> String {
    "pending".to_string()
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpAvailableCommand {
    pub name: String,
    #[serde(default)]
    pub description: String,
}

/// Incremental `session/update` notifications from external ACP agents.
/// Handles both official ACP structured `content` payloads and flat `text` payloads.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "sessionUpdate", rename_all = "snake_case")]
pub enum AcpSessionUpdate {
    AgentThoughtChunk {
        #[serde(default)]
        text: Option<String>,
        #[serde(default)]
        content: Option<Value>,
    },
    AgentMessageChunk {
        #[serde(default)]
        text: Option<String>,
        #[serde(default)]
        content: Option<Value>,
    },
    ToolCall {
        #[serde(rename = "toolCallId")]
        tool_call_id: String,
        #[serde(default)]
        title: String,
        #[serde(default)]
        kind: Option<String>,
        #[serde(default)]
        status: Option<String>,
        #[serde(default)]
        arguments: Value,
        #[serde(rename = "rawInput", default)]
        raw_input: Value,
    },
    ToolCallUpdate {
        #[serde(rename = "toolCallId")]
        tool_call_id: String,
        #[serde(default)]
        status: String,
        #[serde(default)]
        output: Option<String>,
        #[serde(rename = "rawOutput", default)]
        raw_output: Option<Value>,
    },
    Plan {
        #[serde(default)]
        entries: Vec<Value>,
    },
    AvailableCommandsUpdate {
        #[serde(rename = "availableCommands", default)]
        available_commands: Vec<AcpAvailableCommand>,
    },
    CurrentModeUpdate {
        #[serde(rename = "currentModeId", default)]
        current_mode_id: String,
    },
    #[serde(other)]
    Unknown,
}

impl AcpSessionUpdate {
    pub fn extract_chunk_text(text: &Option<String>, content: &Option<Value>) -> Option<String> {
        if let Some(t) = text
            && !t.is_empty()
        {
            return Some(t.clone());
        }
        if let Some(val) = content {
            if let Some(s) = val.as_str() {
                return Some(s.to_string());
            }
            if let Some(s) = val.get("text").and_then(Value::as_str) {
                return Some(s.to_string());
            }
        }
        None
    }

    pub fn parse_plan_entries(entries: &[Value]) -> Vec<AcpPlanEntry> {
        entries
            .iter()
            .filter_map(|v| {
                if let Some(s) = v.as_str() {
                    Some(AcpPlanEntry {
                        content: s.to_string(),
                        status: "pending".to_string(),
                        priority: None,
                    })
                } else {
                    serde_json::from_value::<AcpPlanEntry>(v.clone()).ok()
                }
            })
            .collect()
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpSessionUpdateParams {
    pub session_id: String,
    pub update: AcpSessionUpdate,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpPermissionOption {
    pub option_id: String,
    pub name: String,
    #[serde(default)]
    pub kind: String,
}

/// Supports BOTH official ACP `session/request_permission` (`toolCall` + `options`)
/// and simplified `rago-acp` (`toolCallId`, `toolName`, `summary`, `arguments`).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AcpRequestPermissionParams {
    pub session_id: String,
    #[serde(default)]
    pub tool_call: Option<Value>,
    #[serde(default)]
    pub options: Vec<AcpPermissionOption>,
    #[serde(default)]
    pub tool_call_id: Option<String>,
    #[serde(default)]
    pub tool_name: Option<String>,
    #[serde(default)]
    pub summary: Option<String>,
    #[serde(default)]
    pub arguments: Value,
}

impl AcpRequestPermissionParams {
    pub fn resolved_tool_call_id(&self) -> String {
        if let Some(id) = &self.tool_call_id
            && !id.is_empty()
        {
            return id.clone();
        }
        self.tool_call
            .as_ref()
            .and_then(|tc| tc.get("toolCallId").and_then(Value::as_str))
            .unwrap_or("acp_call")
            .to_string()
    }

    pub fn resolved_tool_name(&self) -> String {
        if let Some(name) = &self.tool_name
            && !name.is_empty()
        {
            return name.clone();
        }
        self.tool_call
            .as_ref()
            .and_then(|tc| {
                tc.get("title")
                    .or_else(|| tc.get("kind"))
                    .and_then(Value::as_str)
            })
            .unwrap_or("acp_action")
            .to_string()
    }

    pub fn resolved_summary(&self) -> String {
        if let Some(s) = &self.summary
            && !s.is_empty()
        {
            return s.clone();
        }
        self.tool_call
            .as_ref()
            .and_then(|tc| tc.get("title").and_then(Value::as_str))
            .unwrap_or("External ACP agent yêu cầu phê duyệt thao tác")
            .to_string()
    }
}

// ---------------------------------------------------------------------------
// Client-side RPCs invoked by ACP Agents (Agent -> Client)
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FsReadTextFileParams {
    pub session_id: String,
    pub path: String,
    #[serde(default)]
    pub line: Option<u32>,
    #[serde(default)]
    pub limit: Option<u32>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FsReadTextFileResult {
    pub content: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FsWriteTextFileParams {
    pub session_id: String,
    pub path: String,
    pub content: String,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FsWriteTextFileResult {}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalCreateParams {
    pub session_id: String,
    pub command: String,
    #[serde(default)]
    pub args: Vec<String>,
    #[serde(default)]
    pub cwd: Option<String>,
    #[serde(default)]
    pub env: BTreeMap<String, String>,
    #[serde(default)]
    pub output_byte_limit: Option<usize>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalCreateResult {
    pub terminal_id: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalOutputParams {
    pub session_id: String,
    pub terminal_id: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalExitStatus {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub exit_code: Option<i32>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub signal: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalOutputResult {
    pub output: String,
    #[serde(default)]
    pub truncated: bool,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub exit_status: Option<TerminalExitStatus>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TerminalRefParams {
    pub session_id: String,
    pub terminal_id: String,
}
