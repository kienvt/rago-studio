//! Cross-device HITL Pending Approval Hub.
//!
//! Unifies approval requests from:
//! - External ACP agents (`session/request_permission`, `fs/write_text_file`, `terminal/create`)
//! - Native Rago Agents (`RunEvent::ApprovalRequired`)
//!
//! Dispatches events simultaneously over SSE (`/v1/studio/approvals/stream`) to both Desktop
//! (`13-hitl-permission-modal`, `06-diff-file-review`) and Mobile (`21-mobile-approvals-queue`),
//! and enforces atomic-once resolution so concurrent approvals never double-execute.

use std::collections::{BTreeMap, HashMap, HashSet};
use std::sync::Arc;
use std::time::Duration;

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use tokio::sync::{RwLock, broadcast, oneshot};
use uuid::Uuid;

use crate::diff::UnifiedDiffPreview;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ApprovalRiskLevel {
    Low,
    Medium,
    High,
    Critical,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ApprovalActionKind {
    WriteFile,
    ExecTerminal,
    ReadOutsideWorkspace,
    ExternalTool,
    AcpPermission,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum StudioApprovalDecision {
    AllowOnce,
    AllowSession,
    Deny,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ApprovalOptionItem {
    pub option_id: String,
    pub label: String,
    pub kind: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PendingApprovalItem {
    pub id: String,
    pub session_id: String,
    pub agent_id: String,
    pub tool_call_id: String,
    pub action_kind: ApprovalActionKind,
    pub tool_name: String,
    pub title: String,
    pub summary: String,
    pub policy_notice: String,
    pub risk_level: ApprovalRiskLevel,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub command_preview: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub diff_preview: Option<UnifiedDiffPreview>,
    #[serde(default)]
    pub options: Vec<ApprovalOptionItem>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ApprovalResolution {
    pub decision: StudioApprovalDecision,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub selected_option_id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub feedback: Option<String>,
    pub decided_by: String,
    pub decided_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum ApprovalStreamEvent {
    Created {
        approval: Box<PendingApprovalItem>,
    },
    Resolved {
        approval_id: String,
        resolution: ApprovalResolution,
    },
}

struct PendingEntry {
    item: PendingApprovalItem,
    tx: oneshot::Sender<ApprovalResolution>,
}

#[derive(Clone)]
pub struct PendingApprovalHub {
    entries: Arc<RwLock<BTreeMap<String, PendingEntry>>>,
    /// `(session_id, action_key)` cache populated when a user selects `AllowSession`.
    session_allow_cache: Arc<RwLock<HashMap<String, HashSet<String>>>>,
    events_tx: broadcast::Sender<ApprovalStreamEvent>,
}

impl Default for PendingApprovalHub {
    fn default() -> Self {
        Self::new()
    }
}

impl PendingApprovalHub {
    pub fn new() -> Self {
        let (events_tx, _) = broadcast::channel(256);
        Self {
            entries: Arc::new(RwLock::new(BTreeMap::new())),
            session_allow_cache: Arc::new(RwLock::new(HashMap::new())),
            events_tx,
        }
    }

    pub fn subscribe(&self) -> broadcast::Receiver<ApprovalStreamEvent> {
        self.events_tx.subscribe()
    }

    pub async fn list_pending(&self) -> Vec<PendingApprovalItem> {
        let guard = self.entries.read().await;
        guard.values().map(|e| e.item.clone()).collect()
    }

    pub async fn pending_count(&self) -> usize {
        self.entries.read().await.len()
    }

    pub async fn is_session_allowed(&self, session_id: &str, action_key: &str) -> bool {
        let guard = self.session_allow_cache.read().await;
        guard
            .get(session_id)
            .is_some_and(|set| set.contains(action_key))
    }

    /// Registers a pending approval and returns `(approval_id, oneshot_rx)` that resolves
    /// as soon as either Desktop or Mobile submits a decision.
    pub async fn register(
        &self,
        mut item: PendingApprovalItem,
    ) -> (String, oneshot::Receiver<ApprovalResolution>) {
        if item.id.trim().is_empty() {
            item.id = format!("apr_{}", Uuid::new_v4().simple());
        }
        let id = item.id.clone();
        let (tx, rx) = oneshot::channel();
        {
            let mut guard = self.entries.write().await;
            guard.insert(
                id.clone(),
                PendingEntry {
                    item: item.clone(),
                    tx,
                },
            );
        }
        let _ = self.events_tx.send(ApprovalStreamEvent::Created {
            approval: Box::new(item),
        });
        (id, rx)
    }

    /// Registers and waits up to `timeout` for a decision; fail-closed (`Deny`) on timeout/drop.
    pub async fn request_and_wait(
        &self,
        item: PendingApprovalItem,
        action_key: &str,
        timeout: Duration,
    ) -> ApprovalResolution {
        if self.is_session_allowed(&item.session_id, action_key).await {
            return ApprovalResolution {
                decision: StudioApprovalDecision::AllowSession,
                selected_option_id: None,
                feedback: None,
                decided_by: "session_cache".to_string(),
                decided_at: Utc::now(),
            };
        }

        let session_id = item.session_id.clone();
        let (id, rx) = self.register(item).await;
        match tokio::time::timeout(timeout, rx).await {
            Ok(Ok(resolution)) => {
                if resolution.decision == StudioApprovalDecision::AllowSession {
                    self.session_allow_cache
                        .write()
                        .await
                        .entry(session_id)
                        .or_default()
                        .insert(action_key.to_string());
                }
                resolution
            }
            _ => {
                // Fail-closed: clean up stale entry and deny.
                let _ = self.entries.write().await.remove(&id);
                let res = ApprovalResolution {
                    decision: StudioApprovalDecision::Deny,
                    selected_option_id: None,
                    feedback: Some("Hết thời gian chờ phê duyệt (fail-closed)".to_string()),
                    decided_by: "timeout".to_string(),
                    decided_at: Utc::now(),
                };
                let _ = self.events_tx.send(ApprovalStreamEvent::Resolved {
                    approval_id: id,
                    resolution: res.clone(),
                });
                res
            }
        }
    }

    /// Atomically resolves a pending approval. Returns `None` if already resolved or unknown.
    pub async fn decide(
        &self,
        approval_id: &str,
        decision: StudioApprovalDecision,
        selected_option_id: Option<String>,
        feedback: Option<String>,
        decided_by: impl Into<String>,
    ) -> Option<ApprovalResolution> {
        let entry = self.entries.write().await.remove(approval_id)?;
        let resolution = ApprovalResolution {
            decision,
            selected_option_id,
            feedback,
            decided_by: decided_by.into(),
            decided_at: Utc::now(),
        };
        if decision == StudioApprovalDecision::AllowSession {
            let mut cache = self.session_allow_cache.write().await;
            let entry_set = cache.entry(entry.item.session_id.clone()).or_default();
            entry_set.insert(format!("{}:{}", entry.item.agent_id, entry.item.tool_name));
            entry_set.insert(format!("acp:{}:*", entry.item.agent_id));
        }
        let _ = entry.tx.send(resolution.clone());
        let _ = self.events_tx.send(ApprovalStreamEvent::Resolved {
            approval_id: approval_id.to_string(),
            resolution: resolution.clone(),
        });
        Some(resolution)
    }

    /// Denies and clears all pending approvals (invoked by Remote Kill Switch).
    pub async fn cancel_all(&self, reason: &str) -> usize {
        let drained: Vec<(String, PendingEntry)> = {
            let mut guard = self.entries.write().await;
            let keys: Vec<String> = guard.keys().cloned().collect();
            keys.into_iter()
                .filter_map(|k| guard.remove(&k).map(|v| (k, v)))
                .collect()
        };
        let count = drained.len();
        for (id, entry) in drained {
            let resolution = ApprovalResolution {
                decision: StudioApprovalDecision::Deny,
                selected_option_id: None,
                feedback: Some(reason.to_string()),
                decided_by: "kill_switch".to_string(),
                decided_at: Utc::now(),
            };
            let _ = entry.tx.send(resolution.clone());
            let _ = self.events_tx.send(ApprovalStreamEvent::Resolved {
                approval_id: id,
                resolution,
            });
        }
        self.session_allow_cache.write().await.clear();
        count
    }
}
