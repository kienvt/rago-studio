//! Live Session PII Vault backing Screen `14-live-session-pii-vault` and two-way PII masking
//! around external ACP agents (`agy acp`, `claude-agent-acp`, `pi-acp`) and built-in `kb-mcp`.

use std::collections::HashMap;
use std::sync::Arc;

use chrono::{DateTime, Utc};
use rago::gov_vn::VnPiiDetectorPlugin;
use rago::{MaskVault, UnmaskPolicy};
use serde::{Deserialize, Serialize};
use tokio::sync::RwLock;

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PiiTokenSummary {
    pub placeholder: String,
    pub entity_type: String,
    pub masked_preview: String,
    pub detected_at: DateTime<Utc>,
}

struct SessionVaultInner {
    vault: MaskVault,
    records: Vec<PiiTokenSummary>,
}

impl SessionVaultInner {
    fn new() -> Self {
        let vault = MaskVault::new().with_plugins(vec![Arc::new(VnPiiDetectorPlugin::default())]);
        Self {
            vault,
            records: Vec::new(),
        }
    }
}

#[derive(Clone, Default)]
pub struct SessionPiiRegistry {
    sessions: Arc<RwLock<HashMap<String, SessionVaultInner>>>,
}

impl SessionPiiRegistry {
    pub fn new() -> Self {
        Self::default()
    }

    /// Masks input text using the session's `MaskVault` + Vietnam PII Pack (CCCD, MST, BHYT,
    /// SĐT, biển số xe, STK, email, API keys) and returns `(masked_text, newly_detected_tokens)`.
    pub async fn mask_for_session(&self, session_id: &str, text: &str) -> (String, usize) {
        let mut guard = self.sessions.write().await;
        let inner = guard
            .entry(session_id.to_string())
            .or_insert_with(SessionVaultInner::new);
        let before = inner.vault.len();
        let masked = inner.vault.mask(text);
        let after = inner.vault.len();

        // Extract any placeholders present in `masked` not yet indexed in `records`.
        for token in extract_rago_placeholders(&masked) {
            if !inner.records.iter().any(|r| r.placeholder == token) {
                let entity_type = infer_entity_type(&token);
                inner.records.push(PiiTokenSummary {
                    placeholder: token,
                    entity_type,
                    masked_preview: "•••••••• (lưu trong RAM zeroize)".to_string(),
                    detected_at: Utc::now(),
                });
            }
        }
        (masked, after.saturating_sub(before))
    }

    /// Unmasks placeholders for authorized local UI rendering.
    pub async fn unmask_for_session(&self, session_id: &str, text: &str) -> String {
        let guard = self.sessions.read().await;
        match guard.get(session_id) {
            Some(inner) => inner.vault.unmask(text, UnmaskPolicy::UnmaskAuthorized),
            None => text.to_string(),
        }
    }

    /// Audited reveal for Screen `14-live-session-pii-vault`: resolves either a single
    /// placeholder or every placeholder stored in `session_id`'s in-memory `MaskVault`.
    pub async fn reveal_for_session(
        &self,
        session_id: &str,
        placeholder: Option<&str>,
    ) -> Vec<(String, String)> {
        let guard = self.sessions.read().await;
        let Some(inner) = guard.get(session_id) else {
            return Vec::new();
        };
        if let Some(target) = placeholder {
            let unmasked = inner.vault.unmask(target, UnmaskPolicy::UnmaskAuthorized);
            return vec![(target.to_string(), unmasked)];
        }
        inner
            .records
            .iter()
            .map(|r| {
                let unmasked = inner
                    .vault
                    .unmask(&r.placeholder, UnmaskPolicy::UnmaskAuthorized);
                (r.placeholder.clone(), unmasked)
            })
            .collect()
    }

    pub async fn list_tokens(&self, session_id: &str) -> Vec<PiiTokenSummary> {
        let guard = self.sessions.read().await;
        guard
            .get(session_id)
            .map(|inner| inner.records.clone())
            .unwrap_or_default()
    }

    pub async fn total_masked_count(&self) -> usize {
        let guard = self.sessions.read().await;
        guard.values().map(|v| v.vault.len()).sum()
    }

    /// Purges a session's in-memory `MaskVault` (drops `Zeroizing<String>` entries).
    pub async fn purge_session(&self, session_id: &str) -> usize {
        let mut guard = self.sessions.write().await;
        guard
            .remove(session_id)
            .map(|inner| inner.vault.len())
            .unwrap_or(0)
    }

    /// Purges ALL sessions from RAM (used by Remote Kill Switch / Vault Lock).
    pub async fn purge_all(&self) -> usize {
        let mut guard = self.sessions.write().await;
        let total = guard.values().map(|v| v.vault.len()).sum();
        guard.clear();
        total
    }
}

fn extract_rago_placeholders(text: &str) -> Vec<String> {
    let mut found = Vec::new();
    let mut rest = text;
    while let Some(start) = rest.find("[[RAGO_") {
        let slice = &rest[start..];
        if let Some(end) = slice.find("]]") {
            let token = &slice[..end + 2];
            found.push(token.to_string());
            rest = &slice[end + 2..];
        } else {
            break;
        }
    }
    found
}

fn infer_entity_type(token: &str) -> String {
    let inner = token.trim_start_matches("[[RAGO_").trim_end_matches("]]");
    match inner.rsplit_once('_') {
        Some((kind, _)) if !kind.is_empty() => kind.to_string(),
        _ => "PII".to_string(),
    }
}
