//! Real local `SKILL.md` Discovery + Built-in Security/Gateway Plugins Registry +
//! Default Execution Permission Mode persistence for RAGO Studio.

use std::collections::{BTreeMap, HashSet};
use std::path::{Path, PathBuf};
use std::sync::Arc;

use serde::{Deserialize, Serialize};
use tokio::sync::RwLock;

use crate::acp::PermissionMode;
use crate::persistence::{load_json_if_exists, save_json_atomic, studio_data_dir};

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SkillEntry {
    pub id: String,
    pub name: String,
    pub description: String,
    /// `"workspace"` | `"user"` | `"builtin"`
    pub scope: String,
    pub path: String,
    pub enabled: bool,
    pub content_preview: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PluginEntry {
    pub id: String,
    pub name: String,
    pub category: String,
    pub version: String,
    pub description: String,
    pub enabled: bool,
    /// Security invariants (e.g. WorkspaceJail, Air-Gap) cannot be turned off.
    pub locked: bool,
    pub status: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
#[serde(rename_all = "camelCase")]
struct PersistedSkillsPlugins {
    #[serde(default)]
    default_permission_mode: PermissionMode,
    #[serde(default)]
    enabled_skill_ids: Vec<String>,
    #[serde(default)]
    disabled_plugin_ids: Vec<String>,
}

#[derive(Clone)]
pub struct SkillsPluginsService {
    data_dir: PathBuf,
    persisted: Arc<RwLock<PersistedSkillsPlugins>>,
}

impl SkillsPluginsService {
    pub fn new(workspace_root: &Path) -> Self {
        let data_dir = studio_data_dir(workspace_root);
        let state_path = data_dir.join("skills_plugins_state.json");
        let loaded = load_json_if_exists::<PersistedSkillsPlugins>(&state_path).unwrap_or_default();
        Self {
            data_dir,
            persisted: Arc::new(RwLock::new(loaded)),
        }
    }

    pub async fn default_permission_mode(&self) -> PermissionMode {
        self.persisted.read().await.default_permission_mode
    }

    pub async fn set_default_permission_mode(&self, mode: PermissionMode) -> PermissionMode {
        let mut guard = self.persisted.write().await;
        guard.default_permission_mode = mode;
        let _ = save_json_atomic(&self.data_dir.join("skills_plugins_state.json"), &*guard);
        mode
    }

    /// Scans real local `SKILL.md` directories in the active workspace + user home.
    pub async fn list_skills(&self, active_workspace: &Path) -> Vec<SkillEntry> {
        let enabled_set: HashSet<String> = self
            .persisted
            .read()
            .await
            .enabled_skill_ids
            .iter()
            .cloned()
            .collect();

        let mut search_roots: Vec<(PathBuf, &str)> = vec![
            (active_workspace.join(".rago").join("skills"), "workspace"),
            (active_workspace.join(".agents").join("skills"), "workspace"),
            (active_workspace.join(".claude").join("skills"), "workspace"),
        ];

        if let Ok(home) = std::env::var("HOME") {
            let home_path = PathBuf::from(home);
            search_roots.push((
                home_path.join(".gemini").join("config").join("skills"),
                "user",
            ));
            search_roots.push((home_path.join(".rago").join("skills"), "user"));
            search_roots.push((
                home_path
                    .join(".gemini")
                    .join("antigravity-cli")
                    .join("builtin")
                    .join("skills"),
                "builtin",
            ));
        }

        let mut seen = BTreeMap::<String, SkillEntry>::new();
        for (root, scope) in search_roots {
            if !root.is_dir() {
                continue;
            }
            let Ok(entries) = std::fs::read_dir(&root) else {
                continue;
            };
            for dir_entry in entries.flatten() {
                let path = dir_entry.path();
                let skill_file = if path.is_dir() {
                    path.join("SKILL.md")
                } else if path
                    .file_name()
                    .map(|n| n.to_string_lossy().eq_ignore_ascii_case("SKILL.md"))
                    .unwrap_or(false)
                {
                    path
                } else {
                    continue;
                };
                if !skill_file.is_file() {
                    continue;
                }
                let Ok(raw) = std::fs::read_to_string(&skill_file) else {
                    continue;
                };
                let folder_name = skill_file
                    .parent()
                    .and_then(|p| p.file_name())
                    .map(|n| n.to_string_lossy().to_string())
                    .unwrap_or_else(|| "skill".to_string());
                let (name, description, body) = parse_skill_frontmatter(&raw, &folder_name);
                let id = format!("{scope}:{}", slugify(&name));
                let preview: String = body.chars().take(240).collect();
                seen.entry(id.clone()).or_insert_with(|| SkillEntry {
                    id: id.clone(),
                    name,
                    description,
                    scope: scope.to_string(),
                    path: skill_file.display().to_string(),
                    enabled: enabled_set.contains(&id),
                    content_preview: preview,
                });
            }
        }

        let mut out: Vec<SkillEntry> = seen.into_values().collect();
        out.sort_by(|a, b| {
            scope_rank(&a.scope)
                .cmp(&scope_rank(&b.scope))
                .then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase()))
        });
        out
    }

    pub async fn read_skill_content(&self, active_workspace: &Path, id: &str) -> Option<String> {
        let skills = self.list_skills(active_workspace).await;
        let skill = skills.into_iter().find(|s| s.id == id)?;
        std::fs::read_to_string(&skill.path).ok()
    }

    pub async fn toggle_skill(&self, id: &str) -> bool {
        let mut guard = self.persisted.write().await;
        let now_enabled = if let Some(pos) = guard.enabled_skill_ids.iter().position(|x| x == id) {
            guard.enabled_skill_ids.remove(pos);
            false
        } else {
            guard.enabled_skill_ids.push(id.to_string());
            true
        };
        let _ = save_json_atomic(&self.data_dir.join("skills_plugins_state.json"), &*guard);
        now_enabled
    }

    /// Builds a concise prompt context prefix containing any enabled `SKILL.md` instructions.
    pub async fn build_active_skills_prompt(&self, active_workspace: &Path) -> Option<String> {
        let skills = self.list_skills(active_workspace).await;
        let enabled: Vec<_> = skills.into_iter().filter(|s| s.enabled).collect();
        if enabled.is_empty() {
            return None;
        }
        let mut buf = String::from(
            "[Active RAGO Studio Skills — hãy tuân thủ các hướng dẫn dưới đây khi phù hợp]\n",
        );
        for s in enabled.into_iter().take(4) {
            if let Ok(raw) = std::fs::read_to_string(&s.path) {
                let snippet: String = raw.chars().take(1800).collect();
                buf.push_str(&format!(
                    "\n--- SKILL: {} ({}) ---\n{}\n",
                    s.name, s.scope, snippet
                ));
            }
        }
        Some(buf)
    }

    pub async fn list_plugins(&self) -> Vec<PluginEntry> {
        let disabled: HashSet<String> = self
            .persisted
            .read()
            .await
            .disabled_plugin_ids
            .iter()
            .cloned()
            .collect();

        let catalog = vec![
            PluginEntry {
                id: "vn-pii-detector".to_string(),
                name: "VN PII Detector (MaskVault 2 chiều)".to_string(),
                category: "Bảo mật & DLP".to_string(),
                version: "0.4.0".to_string(),
                description: "Phát hiện & ẩn danh CCCD 12 số (63 mã tỉnh), MST mod-11, thẻ BHYT, SĐT & biển số xe VN trước khi gửi ra cloud.".to_string(),
                enabled: !disabled.contains("vn-pii-detector"),
                locked: false,
                status: "Đang hoạt động".to_string(),
            },
            PluginEntry {
                id: "workspace-jail".to_string(),
                name: "WorkspaceJail (Cô lập thư mục & chống symlink escape)".to_string(),
                category: "Hàng rào lõi".to_string(),
                version: "0.4.0".to_string(),
                description: "Khóa cứng mọi thao tác đọc/ghi tệp & chạy lệnh của ACP agent trong phạm vi thư mục gốc Workspace (không thể tắt).".to_string(),
                enabled: true,
                locked: true,
                status: "Bắt buộc bật".to_string(),
            },
            PluginEntry {
                id: "policygate-ast".to_string(),
                name: "PolicyGate AST & Glob Denylist".to_string(),
                category: "Hàng rào lõi".to_string(),
                version: "0.4.0".to_string(),
                description: "Ưu tiên Deny > Ask > Allow; chặn tuyệt đối .env, *.pem, ~/.ssh/**, rm -rf /, curl | sh ngay cả ở chế độ Auto.".to_string(),
                enabled: true,
                locked: true,
                status: "Bắt buộc bật".to_string(),
            },
            PluginEntry {
                id: "kb-mcp-server".to_string(),
                name: "kb-mcp (Kho Tri thức Cục bộ SQLite FTS5 + Vec)".to_string(),
                category: "Công cụ MCP".to_string(),
                version: "0.4.0".to_string(),
                description: "Tự động bơm công cụ search_knowledge & read_document_chunk vào mọi External ACP agent qua stdio MCP.".to_string(),
                enabled: !disabled.contains("kb-mcp-server"),
                locked: false,
                status: "Đang hoạt động".to_string(),
            },
            PluginEntry {
                id: "blake3-audit-chain".to_string(),
                name: "Chuỗi băm Kiểm toán BLAKE3 (Tamper-Evident)".to_string(),
                category: "Kiểm toán & Pháp lý".to_string(),
                version: "0.4.0".to_string(),
                description: "Ghi nhận không thể chối bỏ mọi sự kiện HITL, Auto-Approve, đổi Workspace và giải ẩn danh PII theo Luật AI 134/2025.".to_string(),
                enabled: true,
                locked: true,
                status: "Bắt buộc bật".to_string(),
            },
            PluginEntry {
                id: "gateway-telegram".to_string(),
                name: "rago-gateway-telegram (Bot phê duyệt HITL từ xa)".to_string(),
                category: "Cổng tích hợp".to_string(),
                version: "0.4.0".to_string(),
                description: "Kết nối Bot Telegram để nhận yêu cầu phê duyệt HITL inline keyboard và theo dõi tiến trình Agent.".to_string(),
                enabled: !disabled.contains("gateway-telegram"),
                locked: false,
                status: "Sẵn sàng cấu hình".to_string(),
            },
            PluginEntry {
                id: "gateway-zalo".to_string(),
                name: "rago-gateway-zalo (Zalo OA Webhook + MAC verify)".to_string(),
                category: "Cổng tích hợp".to_string(),
                version: "0.4.0".to_string(),
                description: "Tích hợp Zalo OA xác thực chữ ký MAC cho thông báo và duyệt tác vụ cơ quan.".to_string(),
                enabled: !disabled.contains("gateway-zalo"),
                locked: false,
                status: "Sẵn sàng cấu hình".to_string(),
            },
        ];

        catalog
    }

    pub async fn toggle_plugin(&self, id: &str) -> Option<bool> {
        // Locked core security invariants cannot be disabled.
        if matches!(
            id,
            "workspace-jail" | "policygate-ast" | "blake3-audit-chain"
        ) {
            return Some(true);
        }
        let mut guard = self.persisted.write().await;
        let now_enabled = if let Some(pos) = guard.disabled_plugin_ids.iter().position(|x| x == id)
        {
            guard.disabled_plugin_ids.remove(pos);
            true
        } else {
            guard.disabled_plugin_ids.push(id.to_string());
            false
        };
        let _ = save_json_atomic(&self.data_dir.join("skills_plugins_state.json"), &*guard);
        Some(now_enabled)
    }

    pub async fn is_plugin_enabled(&self, id: &str) -> bool {
        !self
            .persisted
            .read()
            .await
            .disabled_plugin_ids
            .iter()
            .any(|x| x == id)
    }
}

fn scope_rank(scope: &str) -> u8 {
    match scope {
        "workspace" => 0,
        "user" => 1,
        _ => 2,
    }
}

fn slugify(s: &str) -> String {
    s.chars()
        .map(|c| {
            if c.is_ascii_alphanumeric() {
                c.to_ascii_lowercase()
            } else {
                '-'
            }
        })
        .collect::<String>()
        .trim_matches('-')
        .to_string()
}

fn parse_skill_frontmatter(raw: &str, fallback_name: &str) -> (String, String, String) {
    let trimmed = raw.trim_start();
    if let Some(rest) = trimmed.strip_prefix("---")
        && let Some(end_idx) = rest.find("\n---")
    {
        let fm = &rest[..end_idx];
        let body = rest[end_idx + 4..].trim().to_string();
        let mut name = fallback_name.to_string();
        let mut desc = String::new();
        for line in fm.lines() {
            let l = line.trim();
            if let Some(v) = l.strip_prefix("name:") {
                let cleaned = v.trim().trim_matches('"').trim_matches('\'');
                if !cleaned.is_empty() {
                    name = cleaned.to_string();
                }
            } else if let Some(v) = l.strip_prefix("description:") {
                desc = v.trim().trim_matches('"').trim_matches('\'').to_string();
            }
        }
        if desc.is_empty() {
            desc = body
                .lines()
                .find(|l| !l.trim().is_empty() && !l.trim().starts_with('#'))
                .unwrap_or("Kỹ năng SKILL.md cục bộ")
                .trim()
                .to_string();
        }
        return (name, desc, body);
    }

    let desc = raw
        .lines()
        .find(|l| !l.trim().is_empty() && !l.trim().starts_with('#'))
        .unwrap_or("Kỹ năng SKILL.md cục bộ")
        .trim()
        .to_string();
    (fallback_name.to_string(), desc, raw.to_string())
}
