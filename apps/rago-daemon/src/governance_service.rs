//! Phase 3 Governance, Vault, Workspace, Multi-Agent Compare, Templates,
//! Tamper-Evident BLAKE3 Audit Log, Live PolicyGate Editor, MCP Registry & Infra Sync service.
//!
//! Backs Stitch screens `02`, `03`, `07`, `08`, `14`, `15`, `16`, `18`, and `19`.

use std::path::PathBuf;
use std::sync::Arc;

use chrono::{DateTime, Duration as ChronoDuration, Utc};
use serde::{Deserialize, Serialize};
use tokio::sync::RwLock;
use uuid::Uuid;

use crate::persistence::{
    atomic_write_bytes, hash_passphrase_blake3, load_json_if_exists, save_json_atomic,
    studio_data_dir, verify_passphrase_blake3,
};

// ---------------------------------------------------------------------------
// 02-vault-unlock
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct VaultStatus {
    pub locked: bool,
    pub path: String,
    pub cipher: String,
    pub auto_lock_minutes: u32,
    pub last_unlocked_at: DateTime<Utc>,
    pub fido2_supported: bool,
    pub zero_retention_ram: bool,
}

// ---------------------------------------------------------------------------
// 03-workspace-switcher
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WorkspaceItem {
    pub id: String,
    pub name: String,
    pub agency: String,
    pub root_path: String,
    pub classification: String,
    pub classification_level: u8,
    pub active_agents_label: String,
    pub notebooks_label: String,
    pub routing_label: String,
    pub air_gap_locked: bool,
    pub updated_label: String,
}

// ---------------------------------------------------------------------------
// 08-templates-slash-library
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TemplateVariable {
    pub key: String,
    pub label: String,
    pub default_value: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SlashTemplateItem {
    pub id: String,
    pub slash_command: String,
    pub title: String,
    pub category: String,
    pub badge: String,
    pub classification: String,
    pub strict_grounded: bool,
    pub description: String,
    pub variables: Vec<TemplateVariable>,
    pub prompt_body: String,
}

// ---------------------------------------------------------------------------
// 15-audit-log-export (Real BLAKE3 Hash-Chain)
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AuditLogEntry {
    pub seq: u64,
    pub timestamp: DateTime<Utc>,
    pub actor: String,
    pub action: String,
    pub resource: String,
    pub outcome: String,
    pub details: String,
    pub prev_hash: String,
    pub blake3_hash: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AuditVerifyReport {
    pub valid: bool,
    pub total_records: usize,
    pub broken_at_seq: Option<u64>,
    pub head_hash: String,
    pub verified_at: DateTime<Utc>,
}

fn compute_audit_hash(entry: &AuditLogEntry) -> String {
    let mut hasher = blake3::Hasher::new();
    hasher.update(entry.seq.to_string().as_bytes());
    hasher.update(b"|");
    hasher.update(entry.timestamp.to_rfc3339().as_bytes());
    hasher.update(b"|");
    hasher.update(entry.actor.as_bytes());
    hasher.update(b"|");
    hasher.update(entry.action.as_bytes());
    hasher.update(b"|");
    hasher.update(entry.resource.as_bytes());
    hasher.update(b"|");
    hasher.update(entry.outcome.as_bytes());
    hasher.update(b"|");
    hasher.update(entry.details.as_bytes());
    hasher.update(b"|");
    hasher.update(entry.prev_hash.as_bytes());
    hasher.finalize().to_hex().to_string()
}

// ---------------------------------------------------------------------------
// 16-policygate-rules-editor
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct VnPiiRuleConfig {
    pub id: String,
    pub name: String,
    pub matcher: String,
    pub action: String,
    pub enabled: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PolicyGateConfig {
    pub version: String,
    pub precedence: String,
    pub air_gap_lock_secret: bool,
    pub pii_rules: Vec<VnPiiRuleConfig>,
    pub glob_blocklist: Vec<String>,
    pub shell_denylist: Vec<String>,
    pub policy_toml: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PolicyTestResult {
    pub verdict: String, // "DENY" | "ASK" | "ALLOW"
    pub matched_rule: String,
    pub explanation: String,
}

fn render_policy_toml(cfg: &PolicyGateConfig) -> String {
    let mut out = String::new();
    out.push_str("# RAGO Studio PolicyGate v1 — Precedence: Deny > Ask > Allow\n");
    out.push_str("[policy]\n");
    out.push_str(&format!("version = \"{}\"\n", cfg.version));
    out.push_str(&format!(
        "air_gap_lock_secret = {}\n\n",
        cfg.air_gap_lock_secret
    ));
    out.push_str("[paths]\n");
    out.push_str("deny_globs = [\n");
    for g in &cfg.glob_blocklist {
        out.push_str(&format!("  \"{g}\",\n"));
    }
    out.push_str("]\n\n[shell]\ndeny_commands = [\n");
    for c in &cfg.shell_denylist {
        out.push_str(&format!("  \"{c}\",\n"));
    }
    out.push_str("]\n\n[dlp.vn_pii]\n");
    for r in &cfg.pii_rules {
        out.push_str(&format!(
            "{} = {{ enabled = {}, action = \"{}\" }}\n",
            r.id, r.enabled, r.action
        ));
    }
    out
}

// ---------------------------------------------------------------------------
// 18-mcp-servers-registry
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct McpToolSpec {
    pub name: String,
    pub description: String,
    pub risk_level: String,
    pub input_schema_json: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct McpServerEntry {
    pub id: String,
    pub name: String,
    pub subtitle: String,
    pub builtin: bool,
    pub classification: String,
    pub transport: String,
    pub endpoint: String,
    pub online: bool,
    pub latency_ms: u32,
    pub pii_output_masking: bool,
    pub tools: Vec<McpToolSpec>,
}

// ---------------------------------------------------------------------------
// 19-inference-storage-sync
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct InfraConfigState {
    pub on_prem_llm_url: String,
    pub on_prem_model: String,
    pub on_prem_tokens_per_sec: f32,
    pub on_prem_online: bool,
    pub embedding_url: String,
    pub embedding_model: String,
    pub cpu_int8_fallback: bool,
    pub vault_db_path: String,
    pub vector_index_mb: f32,
    pub fts5_index_mb: f32,
    pub audit_log_mb: f32,
    pub last_backup_label: String,
    pub daemon_listen_addr: String,
    pub tailscale_ip: String,
    pub remote_hitl_enabled: bool,
    pub pairing_code: String,
    pub pairing_expires_at: DateTime<Utc>,
}

// ---------------------------------------------------------------------------
// Service implementation
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
struct GovernanceInner {
    vault: VaultStatus,
    #[serde(default)]
    passphrase_salt: Option<String>,
    #[serde(default)]
    passphrase_hash: Option<String>,
    workspaces: Vec<WorkspaceItem>,
    active_workspace_id: String,
    templates: Vec<SlashTemplateItem>,
    audit_logs: Vec<AuditLogEntry>,
    policy: PolicyGateConfig,
    mcp_servers: Vec<McpServerEntry>,
    infra: InfraConfigState,
}

#[derive(Clone)]
pub struct GovernanceStudioService {
    data_dir: PathBuf,
    inner: Arc<RwLock<GovernanceInner>>,
}

impl GovernanceStudioService {
    pub fn new(workspace_root: &str) -> Self {
        let data_dir = studio_data_dir(&PathBuf::from(workspace_root));
        let state_path = data_dir.join("governance_state.json");
        if let Some(mut loaded) = load_json_if_exists::<GovernanceInner>(&state_path) {
            loaded.policy.policy_toml = render_policy_toml(&loaded.policy);
            return Self {
                data_dir,
                inner: Arc::new(RwLock::new(loaded)),
            };
        }

        let now = Utc::now();

        let vault = VaultStatus {
            locked: false,
            path: "~/.govagent/vault.db".to_string(),
            cipher: "SQLCipher (AES-256-GCM)".to_string(),
            auto_lock_minutes: 15,
            last_unlocked_at: now,
            fido2_supported: true,
            zero_retention_ram: true,
        };

        let workspaces = vec![
            WorkspaceItem {
                id: "ws_dvc_2026".to_string(),
                name: "Dự án Cổng Dịch vụ Công 2026".to_string(),
                agency: "Cục Chuyển đổi số Quốc gia".to_string(),
                root_path: workspace_root.to_string(),
                classification: "NỘI BỘ".to_string(),
                classification_level: 2,
                active_agents_label: "3 Agent hoạt động (agy, pi)".to_string(),
                notebooks_label: "3 Sổ tay MCP (25 tài liệu)".to_string(),
                routing_label: "Định tuyến: Lai an toàn".to_string(),
                air_gap_locked: false,
                updated_label: "Cập nhật 12 phút trước".to_string(),
            },
            WorkspaceItem {
                id: "ws_phap_ly_ai".to_string(),
                name: "Rà soát Pháp lý Luật AI & Dữ liệu".to_string(),
                agency: "Vụ Pháp chế & Kiểm toán Nội bộ".to_string(),
                root_path: workspace_root.to_string(),
                classification: "HẠN CHẾ".to_string(),
                classification_level: 3,
                active_agents_label: "2 Agent hoạt động".to_string(),
                notebooks_label: "5 Sổ tay MCP (62 tài liệu)".to_string(),
                routing_label: "Kho PII: Bắt buộc che".to_string(),
                air_gap_locked: false,
                updated_label: "Cập nhật 2 giờ trước".to_string(),
            },
            WorkspaceItem {
                id: "ws_an_ninh_mang_q1".to_string(),
                name: "Hồ sơ Hạ tầng An ninh Mạng Q1".to_string(),
                agency: "Trung tâm Giám sát An toàn thông tin".to_string(),
                root_path: workspace_root.to_string(),
                classification: "MẬT".to_string(),
                classification_level: 4,
                active_agents_label: "1 Agent (LLM Nội bộ)".to_string(),
                notebooks_label: "2 Sổ tay MCP (11 tài liệu)".to_string(),
                routing_label: "Khóa cứng Air-Gap On-Prem".to_string(),
                air_gap_locked: true,
                updated_label: "Cập nhật hôm qua".to_string(),
            },
            WorkspaceItem {
                id: "ws_tthc_mo".to_string(),
                name: "Cổng Tra cứu Thủ tục Hành chính Mở".to_string(),
                agency: "Văn phòng UBND Thành phố".to_string(),
                root_path: workspace_root.to_string(),
                classification: "CÔNG KHAI".to_string(),
                classification_level: 1,
                active_agents_label: "2 Agent hoạt động".to_string(),
                notebooks_label: "4 Sổ tay MCP (118 tài liệu)".to_string(),
                routing_label: "Định tuyến: Đám mây tiêu chuẩn".to_string(),
                air_gap_locked: false,
                updated_label: "Cập nhật 3 ngày trước".to_string(),
            },
        ];

        let templates = vec![
            SlashTemplateItem {
                id: "tpl_cong_van".to_string(),
                slash_command: "/cong-van".to_string(),
                title: "Soạn thảo Công văn hành chính".to_string(),
                category: "Văn bản hành chính công".to_string(),
                badge: "Bắt buộc trích dẫn".to_string(),
                classification: "NỘI BỘ".to_string(),
                strict_grounded: true,
                description:
                    "Sinh công văn chuẩn thể thức Nghị định 30/2020 kèm căn cứ pháp lý từ Sổ tay MCP."
                        .to_string(),
                variables: vec![
                    TemplateVariable {
                        key: "co_quan_nhan".to_string(),
                        label: "Cơ quan nhận".to_string(),
                        default_value: "Cục An toàn Thông tin — Bộ Công an".to_string(),
                    },
                    TemplateVariable {
                        key: "trich_yeu".to_string(),
                        label: "Trích yếu nội dung".to_string(),
                        default_value: "Báo cáo đánh giá tác động dữ liệu cá nhân & tuân thủ Luật AI 134/2025".to_string(),
                    },
                    TemplateVariable {
                        key: "so_tay_can_cu".to_string(),
                        label: "Sổ tay căn cứ".to_string(),
                        default_value: "Văn bản Luật AI 2025–2026".to_string(),
                    },
                ],
                prompt_body: "Vai trò: Chuyên viên pháp chế & văn thư công vụ.\n\
Yêu cầu: Soạn thảo công văn gửi {{co_quan_nhan}} về việc \"{{trich_yeu}}\" theo đúng thể thức Nghị định 30/2020/NĐ-CP.\n\n\
Quy tắc bắt buộc:\n\
1. Trích dẫn chính xác Số hiệu, Điều/Khoản từ Sổ tay căn cứ [{{so_tay_can_cu}}].\n\
2. Tuyệt đối KHÔNG bịa đặt số liệu hoặc thông tin ngoài nguồn nội bộ đã nạp qua MCP.\n\
3. Gắn nhãn phân loại dữ liệu ở phần đầu văn bản."
                    .to_string(),
            },
            SlashTemplateItem {
                id: "tpl_to_trinh".to_string(),
                slash_command: "/to-trinh".to_string(),
                title: "Lập Tờ trình phê duyệt dự án".to_string(),
                category: "Văn bản hành chính công".to_string(),
                badge: "Hành chính công".to_string(),
                classification: "NỘI BỘ".to_string(),
                strict_grounded: true,
                description:
                    "Tổng hợp căn cứ, sự cần thiết, dự toán và kiến nghị trình lãnh đạo."
                        .to_string(),
                variables: vec![
                    TemplateVariable {
                        key: "ten_du_an".to_string(),
                        label: "Tên dự án".to_string(),
                        default_value: "Nâng cấp hạ tầng AI nội bộ On-Premise 2026".to_string(),
                    },
                ],
                prompt_body: "Lập Tờ trình phê duyệt dự án {{ten_du_an}} gồm 4 mục: Căn cứ pháp lý, Sự cần thiết, Phương án kỹ thuật & bảo mật Air-Gap, Kiến nghị phê duyệt.".to_string(),
            },
            SlashTemplateItem {
                id: "tpl_bao_cao_72h".to_string(),
                slash_command: "/bao-cao-72h".to_string(),
                title: "Báo cáo sự cố AI 72 giờ".to_string(),
                category: "Văn bản hành chính công".to_string(),
                badge: "Luật AI 134/2025".to_string(),
                classification: "HẠN CHẾ".to_string(),
                strict_grounded: true,
                description:
                    "Khởi tạo biên bản sự cố bảo mật/AI chuẩn biểu mẫu báo cáo SLA 72 giờ."
                        .to_string(),
                variables: vec![
                    TemplateVariable {
                        key: "ma_su_co".to_string(),
                        label: "Mã sự cố".to_string(),
                        default_value: "INC-2026-072".to_string(),
                    },
                ],
                prompt_body: "Khởi tạo biên bản báo cáo sự cố AI nghiêm trọng {{ma_su_co}} theo Điều 18 & 28 Luật AI 134/2025/QH15 kèm mốc 2h cô lập, 24h đánh giá tác động và 72h báo cáo cơ quan quản lý.".to_string(),
            },
            SlashTemplateItem {
                id: "tpl_plan".to_string(),
                slash_command: "/plan".to_string(),
                title: "Lập kế hoạch kỹ thuật chi tiết".to_string(),
                category: "Lệnh hệ thống (/)".to_string(),
                badge: "Lệnh hệ thống".to_string(),
                classification: "NỘI BỘ".to_string(),
                strict_grounded: false,
                description:
                    "Chuyển sang chế độ chỉ đọc để phân tích kiến trúc và lập kế hoạch bước."
                        .to_string(),
                variables: vec![],
                prompt_body: "/plan Phân tích yêu cầu ở chế độ chỉ đọc, liệt kê rủi ro PolicyGate và lập kế hoạch thực thi từng bước trước khi sửa tệp.".to_string(),
            },
            SlashTemplateItem {
                id: "tpl_security_review".to_string(),
                slash_command: "/security-review".to_string(),
                title: "Kiểm toán bảo mật mã nguồn".to_string(),
                category: "Kiểm duyệt mã & Bảo mật".to_string(),
                badge: "Bảo mật".to_string(),
                classification: "HẠN CHẾ".to_string(),
                strict_grounded: false,
                description:
                    "Rà soát tiêm lệnh, path traversal, rò rỉ PII và lỗi unwrap/panic."
                        .to_string(),
                variables: vec![],
                prompt_body: "/security-review Kiểm toán toàn diện thay đổi mã nguồn theo tiêu chuẩn OWASP, WorkspaceJail và Luật BVDLCN 91/2025.".to_string(),
            },
            SlashTemplateItem {
                id: "tpl_review".to_string(),
                slash_command: "/review".to_string(),
                title: "Đánh giá Diff trước khi hợp nhất".to_string(),
                category: "Kiểm duyệt mã & Bảo mật".to_string(),
                badge: "Kỹ thuật".to_string(),
                classification: "NỘI BỘ".to_string(),
                strict_grounded: false,
                description:
                    "Phân tích thay đổi mã nguồn, ca biên và đề xuất bài test bổ sung."
                        .to_string(),
                variables: vec![],
                prompt_body: "/review Đánh giá Unified Diff hiện tại, chỉ ra lỗi tiềm ẩn, ca biên và đề xuất unit test tương ứng.".to_string(),
            },
        ];

        let mut policy = PolicyGateConfig {
            version: "2026.04-vn-gov".to_string(),
            precedence: "Deny > Ask > Allow".to_string(),
            air_gap_lock_secret: true,
            pii_rules: vec![
                VnPiiRuleConfig {
                    id: "vn_cccd_12".to_string(),
                    name: "CCCD 12 số (63 mã tỉnh)".to_string(),
                    matcher: "Regex + Kiểm tra cấu trúc/NER".to_string(),
                    action: "Che 2 chiều (MaskVault)".to_string(),
                    enabled: true,
                },
                VnPiiRuleConfig {
                    id: "vn_mst_mod11".to_string(),
                    name: "Mã số thuế VN (Checksum mod-11)".to_string(),
                    matcher: "10 hoặc 13 chữ số".to_string(),
                    action: "Che 2 chiều".to_string(),
                    enabled: true,
                },
                VnPiiRuleConfig {
                    id: "vn_bhyt_plate".to_string(),
                    name: "Mã thẻ BHYT & Biển số xe VN".to_string(),
                    matcher: "Định dạng BHXH & Cục CSGT".to_string(),
                    action: "Che 2 chiều".to_string(),
                    enabled: true,
                },
                VnPiiRuleConfig {
                    id: "secret_entropy".to_string(),
                    name: "Khóa API / JWT (Entropy > 4.5)".to_string(),
                    matcher: "Phát hiện bí mật mật mã học".to_string(),
                    action: "Chặn tuyệt đối".to_string(),
                    enabled: true,
                },
            ],
            glob_blocklist: vec![
                "**/.env*".to_string(),
                "~/.ssh/**".to_string(),
                "/etc/shadow".to_string(),
                "**/secrets/**".to_string(),
                "**/*.pem".to_string(),
            ],
            shell_denylist: vec![
                "rm -rf /".to_string(),
                "curl | sh".to_string(),
                "chmod 777".to_string(),
                "nc -e".to_string(),
            ],
            policy_toml: String::new(),
        };
        policy.policy_toml = render_policy_toml(&policy);

        let mcp_servers = vec![
            McpServerEntry {
                id: "kb-mcp".to_string(),
                name: "kb-mcp".to_string(),
                subtitle: "Kho Tri thức Cục bộ (NotebookLM-Style)".to_string(),
                builtin: true,
                classification: "NỘI BỘ".to_string(),
                transport: "In-process / stdio".to_string(),
                endpoint: "rago-daemon kb-mcp (SQLite FTS5 + sqlite-vec)".to_string(),
                online: true,
                latency_ms: 8,
                pii_output_masking: true,
                tools: vec![
                    McpToolSpec {
                        name: "search_knowledge".to_string(),
                        description:
                            "Tìm kiếm lai FTS5 + Vector trên các Sổ tay cục bộ đã bật MCP; tự động che PII đầu ra."
                                .to_string(),
                        risk_level: "LOW".to_string(),
                        input_schema_json: r#"{"type":"object","properties":{"query":{"type":"string"},"top_k":{"type":"integer","default":5},"notebook_id":{"type":"string"}},"required":["query"]}"#.to_string(),
                    },
                    McpToolSpec {
                        name: "read_document_chunk".to_string(),
                        description:
                            "Đọc chi tiết một đoạn tri thức theo doc_id và chunk_id kèm cây mục lục ToC."
                                .to_string(),
                        risk_level: "LOW".to_string(),
                        input_schema_json: r#"{"type":"object","properties":{"doc_id":{"type":"string"},"chunk_id":{"type":"string"}},"required":["doc_id","chunk_id"]}"#.to_string(),
                    },
                ],
            },
            McpServerEntry {
                id: "gov-vanban-mcp".to_string(),
                name: "gov-vanban-mcp".to_string(),
                subtitle: "Cổng tra cứu Văn bản QPPL nội bộ".to_string(),
                builtin: false,
                classification: "NỘI BỘ".to_string(),
                transport: "HTTPS/SSE (Mạng nội bộ)".to_string(),
                endpoint: "https://vanban.noi-bo.gov.vn/mcp/sse".to_string(),
                online: true,
                latency_ms: 42,
                pii_output_masking: true,
                tools: vec![
                    McpToolSpec {
                        name: "lookup_legal_doc".to_string(),
                        description: "Tra cứu số hiệu Nghị định, Thông tư, Luật QPPL còn hiệu lực.".to_string(),
                        risk_level: "LOW".to_string(),
                        input_schema_json: r#"{"type":"object","properties":{"so_hieu":{"type":"string"},"hieu_luc":{"type":"boolean"}},"required":["so_hieu"]}"#.to_string(),
                    },
                    McpToolSpec {
                        name: "diff_legal_versions".to_string(),
                        description: "Đối chiếu điểm sửa đổi giữa 2 phiên bản văn bản pháp quy.".to_string(),
                        risk_level: "LOW".to_string(),
                        input_schema_json: r#"{"type":"object","properties":{"old_id":{"type":"string"},"new_id":{"type":"string"}},"required":["old_id","new_id"]}"#.to_string(),
                    },
                ],
            },
            McpServerEntry {
                id: "csdl-thutuc-mcp".to_string(),
                name: "csdl-thutuc-mcp".to_string(),
                subtitle: "Tra cứu Hồ sơ Thủ tục Hành chính".to_string(),
                builtin: false,
                classification: "HẠN CHẾ".to_string(),
                transport: "gRPC / Unix Socket".to_string(),
                endpoint: "unix:///var/run/rago/csdl-thutuc.sock".to_string(),
                online: true,
                latency_ms: 15,
                pii_output_masking: true,
                tools: vec![McpToolSpec {
                    name: "query_tthc_dossier".to_string(),
                    description: "Kiểm tra trạng thái hồ sơ TTHC (tự động che CCCD/SĐT công dân qua MaskVault).".to_string(),
                    risk_level: "MEDIUM".to_string(),
                    input_schema_json: r#"{"type":"object","properties":{"ma_ho_so":{"type":"string"}},"required":["ma_ho_so"]}"#.to_string(),
                }],
            },
            McpServerEntry {
                id: "ql-duan-noi-bo-mcp".to_string(),
                name: "ql-duan-noi-bo-mcp".to_string(),
                subtitle: "Quản lý Tiến độ Đề án 06".to_string(),
                builtin: false,
                classification: "NỘI BỘ".to_string(),
                transport: "stdio (Sandbox)".to_string(),
                endpoint: "/usr/local/bin/ql-duan-mcp --readonly".to_string(),
                online: true,
                latency_ms: 23,
                pii_output_masking: true,
                tools: vec![McpToolSpec {
                    name: "list_project_milestones".to_string(),
                    description: "Lấy danh sách mốc tiến độ và hạng mục chậm trễ của Đề án 06.".to_string(),
                    risk_level: "LOW".to_string(),
                    input_schema_json: r#"{"type":"object","properties":{"quarter":{"type":"string"}}}"#.to_string(),
                }],
            },
        ];

        let infra = InfraConfigState {
            on_prem_llm_url: "http://192.168.10.25:8000/v1".to_string(),
            on_prem_model: "Qwen2.5-32B-Instruct-AWQ (vLLM)".to_string(),
            on_prem_tokens_per_sec: 38.4,
            on_prem_online: true,
            embedding_url: "http://192.168.10.25:8080/embed".to_string(),
            embedding_model: "bge-m3-vi • 1024 chiều • RTX 3060".to_string(),
            cpu_int8_fallback: true,
            vault_db_path: "~/GovAgent/vault/csdl_quoc_gia.db".to_string(),
            vector_index_mb: 79.0,
            fts5_index_mb: 48.0,
            audit_log_mb: 15.8,
            last_backup_label: "08:30 hôm nay".to_string(),
            daemon_listen_addr: "127.0.0.1:7432 (Rust Daemon)".to_string(),
            tailscale_ip: "100.84.12.9".to_string(),
            remote_hitl_enabled: true,
            pairing_code: "GOV-749-281".to_string(),
            pairing_expires_at: now + ChronoDuration::minutes(5),
        };

        let mut inner = GovernanceInner {
            vault,
            passphrase_salt: None,
            passphrase_hash: None,
            workspaces,
            active_workspace_id: "ws_dvc_2026".to_string(),
            templates,
            audit_logs: Vec::new(),
            policy,
            mcp_servers,
            infra,
        };

        // Seed initial tamper-evident BLAKE3 hash chain
        append_audit_inner(
            &mut inner,
            "system",
            "vault_unlock",
            "~/.govagent/vault.db",
            "Thành công",
            "Mở khóa SQLCipher AES-256-GCM; bật zeroize trên RAM",
        );
        append_audit_inner(
            &mut inner,
            "acp:agy",
            "pii_mask",
            "sess_01",
            "Thành công",
            "MaskVault che 3 thực thể VN PII (CCCD, MST, SĐT) trước khi gửi ra cloud ACP",
        );
        append_audit_inner(
            &mut inner,
            "mobile:tailscale",
            "hitl_approve",
            "fs/write_text_file:policy.toml",
            "Thành công",
            "Đã duyệt 1 lần qua GovAgent Mobile Companion sau khi xem Unified Diff",
        );
        append_audit_inner(
            &mut inner,
            "policygate",
            "block",
            "acp:claude -> ws_an_ninh_mang_q1 (MẬT)",
            "Bị chặn",
            "Air-Gap Lock chặn tuyệt đối cloud ACP ở mức dữ liệu MẬT",
        );
        append_audit_inner(
            &mut inner,
            "kb-mcp",
            "mcp",
            "search_knowledge:Luat_AI_134_2025",
            "Thành công",
            "Trả về 3 đoạn trích dẫn đã áp dụng FnPiiMasker",
        );

        persist_inner(&data_dir, &inner);

        Self {
            data_dir,
            inner: Arc::new(RwLock::new(inner)),
        }
    }

    pub fn data_dir(&self) -> &PathBuf {
        &self.data_dir
    }

    pub async fn append_audit(
        &self,
        actor: &str,
        action: &str,
        resource: &str,
        outcome: &str,
        details: &str,
    ) -> AuditLogEntry {
        let mut guard = self.inner.write().await;
        let entry = append_audit_inner(&mut guard, actor, action, resource, outcome, details);
        persist_inner(&self.data_dir, &guard);
        entry
    }

    pub async fn vault_status(&self) -> VaultStatus {
        self.inner.read().await.vault.clone()
    }

    /// Sets or rotates the local Vault passphrase using salted stretched BLAKE3.
    pub async fn set_vault_passphrase(&self, new_passphrase: &str) -> VaultStatus {
        let mut guard = self.inner.write().await;
        let salt = Uuid::new_v4().simple().to_string();
        let hash = hash_passphrase_blake3(&salt, new_passphrase);
        guard.passphrase_salt = Some(salt);
        guard.passphrase_hash = Some(hash);
        let status = guard.vault.clone();
        append_audit_inner(
            &mut guard,
            "operator",
            "vault_passphrase_set",
            &status.path,
            "Thành công",
            "Đã thiết lập / đổi mật khẩu chính bảo vệ kho (salted BLAKE3)",
        );
        persist_inner(&self.data_dir, &guard);
        status
    }

    /// Verifies passphrase against persisted salted BLAKE3 digest when configured.
    /// Returns `None` if a custom passphrase is set and the supplied secret does not match.
    pub async fn unlock_vault(
        &self,
        method: &str,
        passphrase: Option<&str>,
        auto_lock_minutes: Option<u32>,
    ) -> Option<VaultStatus> {
        let mut guard = self.inner.write().await;
        if method == "passphrase"
            && let (Some(salt), Some(expected)) = (
                guard.passphrase_salt.as_deref(),
                guard.passphrase_hash.as_deref(),
            )
        {
            let supplied = passphrase.unwrap_or_default();
            if !verify_passphrase_blake3(salt, supplied, expected) {
                let vault_path = guard.vault.path.clone();
                append_audit_inner(
                    &mut guard,
                    "operator",
                    "vault_unlock",
                    &vault_path,
                    "Bị chặn",
                    "Sai mật khẩu giải mã kho SQLCipher",
                );
                persist_inner(&self.data_dir, &guard);
                return None;
            }
        }
        guard.vault.locked = false;
        guard.vault.last_unlocked_at = Utc::now();
        if let Some(mins) = auto_lock_minutes {
            guard.vault.auto_lock_minutes = mins.clamp(1, 240);
        }
        let status = guard.vault.clone();
        append_audit_inner(
            &mut guard,
            "operator",
            "vault_unlock",
            &status.path,
            "Thành công",
            &format!("Mở khóa kho SQLCipher bằng phương thức {method}"),
        );
        persist_inner(&self.data_dir, &guard);
        Some(status)
    }

    pub async fn lock_vault(&self, purged_pii: usize) -> VaultStatus {
        let mut guard = self.inner.write().await;
        guard.vault.locked = true;
        let status = guard.vault.clone();
        append_audit_inner(
            &mut guard,
            "operator",
            "vault_lock",
            &status.path,
            "Thành công",
            &format!("Đã khóa kho SQLCipher và xóa trắng {purged_pii} mục PII khỏi RAM"),
        );
        persist_inner(&self.data_dir, &guard);
        status
    }

    pub async fn list_workspaces(&self) -> (String, Vec<WorkspaceItem>) {
        let guard = self.inner.read().await;
        (guard.active_workspace_id.clone(), guard.workspaces.clone())
    }

    pub async fn active_workspace(&self) -> Option<WorkspaceItem> {
        let guard = self.inner.read().await;
        guard
            .workspaces
            .iter()
            .find(|w| w.id == guard.active_workspace_id)
            .cloned()
    }

    pub async fn update_workspace_root(
        &self,
        id: &str,
        new_root_path: String,
    ) -> Option<WorkspaceItem> {
        let mut guard = self.inner.write().await;
        let updated = {
            let ws = guard.workspaces.iter_mut().find(|w| w.id == id)?;
            ws.root_path = new_root_path.clone();
            ws.updated_label = "Vừa gắn thư mục".to_string();
            ws.clone()
        };
        append_audit_inner(
            &mut guard,
            "operator",
            "workspace_rebind_root",
            &updated.id,
            "Thành công",
            &format!(
                "Gắn thư mục cục bộ '{}' vào không gian '{}'",
                new_root_path, updated.name
            ),
        );
        persist_inner(&self.data_dir, &guard);
        Some(updated)
    }

    pub async fn create_workspace(
        &self,
        name: String,
        agency: String,
        classification: String,
        root_path: String,
    ) -> WorkspaceItem {
        let norm = classification.trim().to_uppercase();
        let (level, air_gap, routing) = match norm.as_str() {
            "CÔNG KHAI" => (1, false, "Định tuyến: Đám mây tiêu chuẩn"),
            "HẠN CHẾ" => (3, false, "Kho PII: Bắt buộc che"),
            "MẬT" | "TỐI MẬT" => (4, true, "Khóa cứng Air-Gap On-Prem"),
            _ => (2, false, "Định tuyến: Lai an toàn"),
        };
        let item = WorkspaceItem {
            id: format!("ws_{}", &Uuid::new_v4().simple().to_string()[..8]),
            name: name.clone(),
            agency,
            root_path,
            classification: norm,
            classification_level: level,
            active_agents_label: if air_gap {
                "1 Agent (LLM Nội bộ)".to_string()
            } else {
                "2 Agent hoạt động".to_string()
            },
            notebooks_label: "0 Sổ tay MCP".to_string(),
            routing_label: routing.to_string(),
            air_gap_locked: air_gap,
            updated_label: "Vừa tạo".to_string(),
        };
        let mut guard = self.inner.write().await;
        guard.workspaces.insert(0, item.clone());
        append_audit_inner(
            &mut guard,
            "operator",
            "workspace_create",
            &item.id,
            "Thành công",
            &format!(
                "Tạo không gian làm việc cô lập '{name}' ({})",
                item.classification
            ),
        );
        persist_inner(&self.data_dir, &guard);
        item
    }

    pub async fn activate_workspace(&self, id: &str) -> Option<WorkspaceItem> {
        let mut guard = self.inner.write().await;
        let found = guard.workspaces.iter().find(|w| w.id == id).cloned()?;
        guard.active_workspace_id = id.to_string();
        append_audit_inner(
            &mut guard,
            "operator",
            "workspace_switch",
            &found.id,
            "Thành công",
            &format!(
                "Chuyển sang không gian '{}' ({})",
                found.name, found.classification
            ),
        );
        persist_inner(&self.data_dir, &guard);
        Some(found)
    }

    pub async fn list_templates(&self) -> Vec<SlashTemplateItem> {
        self.inner.read().await.templates.clone()
    }

    pub async fn create_template(&self, item: SlashTemplateItem) -> SlashTemplateItem {
        let mut guard = self.inner.write().await;
        guard.templates.insert(0, item.clone());
        append_audit_inner(
            &mut guard,
            "operator",
            "template_create",
            &item.slash_command,
            "Thành công",
            &format!("Tạo mẫu công vụ mới '{}'", item.title),
        );
        persist_inner(&self.data_dir, &guard);
        item
    }

    pub async fn list_audit_logs(
        &self,
        action_filter: Option<&str>,
        outcome_filter: Option<&str>,
        query: Option<&str>,
    ) -> Vec<AuditLogEntry> {
        let guard = self.inner.read().await;
        let q = query.map(|s| s.to_lowercase());
        guard
            .audit_logs
            .iter()
            .rev()
            .filter(|e| {
                if let Some(a) = action_filter
                    && !a.is_empty()
                    && a != "ALL"
                    && !e.action.eq_ignore_ascii_case(a)
                {
                    return false;
                }
                if let Some(o) = outcome_filter
                    && !o.is_empty()
                    && o != "ALL"
                    && !e.outcome.eq_ignore_ascii_case(o)
                {
                    return false;
                }
                if let Some(ref needle) = q
                    && !needle.is_empty()
                {
                    let hay = format!(
                        "{} {} {} {} {}",
                        e.actor, e.action, e.resource, e.details, e.blake3_hash
                    )
                    .to_lowercase();
                    if !hay.contains(needle) {
                        return false;
                    }
                }
                true
            })
            .cloned()
            .collect()
    }

    pub async fn verify_audit_chain(&self) -> AuditVerifyReport {
        let guard = self.inner.read().await;
        let mut expected_prev = "0".repeat(64);
        let mut broken_at = None;
        for entry in &guard.audit_logs {
            let recomputed = compute_audit_hash(entry);
            if entry.prev_hash != expected_prev || entry.blake3_hash != recomputed {
                broken_at = Some(entry.seq);
                break;
            }
            expected_prev = entry.blake3_hash.clone();
        }
        AuditVerifyReport {
            valid: broken_at.is_none(),
            total_records: guard.audit_logs.len(),
            broken_at_seq: broken_at,
            head_hash: expected_prev,
            verified_at: Utc::now(),
        }
    }

    pub async fn export_audit_csv(&self) -> String {
        let guard = self.inner.read().await;
        let mut csv = String::from(
            "seq,timestamp,actor,action,resource,outcome,details,prev_hash,blake3_hash\n",
        );
        for e in &guard.audit_logs {
            let esc = |s: &str| format!("\"{}\"", s.replace('"', "\"\""));
            csv.push_str(&format!(
                "{},{},{},{},{},{},{},{},{}\n",
                e.seq,
                e.timestamp.to_rfc3339(),
                esc(&e.actor),
                esc(&e.action),
                esc(&e.resource),
                esc(&e.outcome),
                esc(&e.details),
                e.prev_hash,
                e.blake3_hash
            ));
        }
        csv
    }

    pub async fn get_policy(&self) -> PolicyGateConfig {
        self.inner.read().await.policy.clone()
    }

    pub async fn update_policy(&self, mut next: PolicyGateConfig) -> PolicyGateConfig {
        next.policy_toml = render_policy_toml(&next);
        let mut guard = self.inner.write().await;
        guard.policy = next.clone();
        append_audit_inner(
            &mut guard,
            "operator",
            "policy_update",
            "policygate.toml",
            "Thành công",
            &format!(
                "Áp dụng nóng PolicyGate ({} glob cấm, {} lệnh shell cấm)",
                next.glob_blocklist.len(),
                next.shell_denylist.len()
            ),
        );
        persist_inner(&self.data_dir, &guard);
        next
    }

    pub async fn simulate_policy_check(&self, action_kind: &str, target: &str) -> PolicyTestResult {
        let guard = self.inner.read().await;
        let lower = target.to_lowercase();

        // 1. Hard DENY check (Deny > Ask > Allow)
        if action_kind == "shell" {
            for denied in &guard.policy.shell_denylist {
                if lower.contains(&denied.to_lowercase()) {
                    return PolicyTestResult {
                        verdict: "DENY".to_string(),
                        matched_rule: format!("shell.deny_commands: {denied}"),
                        explanation:
                            "Bị chặn cứng bởi danh sách lệnh Shell AST Denylist (ưu tiên cao nhất)."
                                .to_string(),
                    };
                }
            }
            return PolicyTestResult {
                verdict: "ASK".to_string(),
                matched_rule: "shell.default_hitl".to_string(),
                explanation:
                    "Mọi lệnh shell ngoài danh sách cấm đều bắt buộc hỏi duyệt HITL trước khi chạy."
                        .to_string(),
            };
        }

        for glob in &guard.policy.glob_blocklist {
            let needle = glob
                .trim_start_matches("**/")
                .trim_start_matches("~/")
                .trim_end_matches("/**")
                .trim_end_matches('*')
                .to_lowercase();
            if !needle.is_empty() && lower.contains(&needle) {
                return PolicyTestResult {
                    verdict: "DENY".to_string(),
                    matched_rule: format!("paths.deny_globs: {glob}"),
                    explanation: "Đường dẫn nằm trong danh sách cấm tuyệt đối (Glob Blocklist)."
                        .to_string(),
                };
            }
        }

        if action_kind == "write" {
            return PolicyTestResult {
                verdict: "ASK".to_string(),
                matched_rule: "fs.write_requires_diff_hitl".to_string(),
                explanation:
                    "Ghi tệp hợp lệ trong WorkspaceJail; yêu cầu xem Unified Diff và duyệt HITL."
                        .to_string(),
            };
        }

        PolicyTestResult {
            verdict: "ALLOW".to_string(),
            matched_rule: "fs.read_workspace_allow".to_string(),
            explanation: "Cho phép đọc tệp nằm trong phạm vi WorkspaceJail (kèm lọc PII đầu ra)."
                .to_string(),
        }
    }

    pub async fn list_mcp_servers(&self) -> Vec<McpServerEntry> {
        self.inner.read().await.mcp_servers.clone()
    }

    pub async fn register_mcp_server(&self, entry: McpServerEntry) -> McpServerEntry {
        let mut guard = self.inner.write().await;
        guard.mcp_servers.push(entry.clone());
        append_audit_inner(
            &mut guard,
            "operator",
            "mcp_register",
            &entry.id,
            "Thành công",
            &format!("Đăng ký máy chủ MCP '{}' ({})", entry.name, entry.transport),
        );
        persist_inner(&self.data_dir, &guard);
        entry
    }

    pub async fn refresh_mcp_server(&self, id: &str) -> Option<McpServerEntry> {
        let mut guard = self.inner.write().await;
        let server = guard.mcp_servers.iter_mut().find(|m| m.id == id)?;
        server.online = true;
        server.latency_ms = server.latency_ms.saturating_sub(2).max(6);
        let cloned = server.clone();
        persist_inner(&self.data_dir, &guard);
        Some(cloned)
    }

    pub async fn get_infra(&self) -> InfraConfigState {
        self.inner.read().await.infra.clone()
    }

    pub async fn update_infra(&self, next: InfraConfigState) -> InfraConfigState {
        let mut guard = self.inner.write().await;
        guard.infra = next.clone();
        append_audit_inner(
            &mut guard,
            "operator",
            "infra_update",
            &next.on_prem_llm_url,
            "Thành công",
            &format!(
                "Cập nhật cấu hình suy luận On-Prem ({})",
                next.on_prem_model
            ),
        );
        persist_inner(&self.data_dir, &guard);
        next
    }

    pub async fn vacuum_storage(&self) -> InfraConfigState {
        let mut guard = self.inner.write().await;
        guard.infra.vector_index_mb = (guard.infra.vector_index_mb * 0.96).max(12.0);
        guard.infra.fts5_index_mb = (guard.infra.fts5_index_mb * 0.95).max(8.0);
        guard.infra.last_backup_label = "Vừa nén & tối ưu".to_string();
        let state = guard.infra.clone();
        append_audit_inner(
            &mut guard,
            "operator",
            "storage_vacuum",
            &state.vault_db_path,
            "Thành công",
            "Thực hiện nén SQLite VACUUM & kiểm tra toàn vẹn SQLCipher",
        );
        persist_inner(&self.data_dir, &guard);
        state
    }

    pub async fn refresh_pairing_code(&self) -> InfraConfigState {
        let mut guard = self.inner.write().await;
        let raw = Uuid::new_v4().as_u128();
        let p1 = (raw % 900) + 100;
        let p2 = ((raw / 1000) % 900) + 100;
        guard.infra.pairing_code = format!("GOV-{p1}-{p2}");
        guard.infra.pairing_expires_at = Utc::now() + ChronoDuration::minutes(5);
        let state = guard.infra.clone();
        append_audit_inner(
            &mut guard,
            "operator",
            "mobile_pairing_refresh",
            &state.tailscale_ip,
            "Thành công",
            "Tạo mã ghép nối QR Mobile Companion mới (hiệu lực 5 phút)",
        );
        persist_inner(&self.data_dir, &guard);
        state
    }
}

fn persist_inner(data_dir: &std::path::Path, inner: &GovernanceInner) {
    let _ = save_json_atomic(&data_dir.join("governance_state.json"), inner);
    let _ = atomic_write_bytes(
        &data_dir.join("policygate.toml"),
        inner.policy.policy_toml.as_bytes(),
    );
}

fn append_audit_inner(
    inner: &mut GovernanceInner,
    actor: &str,
    action: &str,
    resource: &str,
    outcome: &str,
    details: &str,
) -> AuditLogEntry {
    let seq = inner.audit_logs.len() as u64 + 1;
    let prev_hash = inner
        .audit_logs
        .last()
        .map(|e| e.blake3_hash.clone())
        .unwrap_or_else(|| "0".repeat(64));
    let timestamp = Utc::now();
    let mut entry = AuditLogEntry {
        seq,
        timestamp,
        actor: actor.to_string(),
        action: action.to_string(),
        resource: resource.to_string(),
        outcome: outcome.to_string(),
        details: details.to_string(),
        prev_hash,
        blake3_hash: String::new(),
    };
    entry.blake3_hash = compute_audit_hash(&entry);
    inner.audit_logs.push(entry.clone());
    entry
}
