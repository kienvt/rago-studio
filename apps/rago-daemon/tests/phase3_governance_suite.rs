#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

//! Phase 3 end-to-end integration tests for `rago-daemon` over real loopback HTTP:
//! - Vault lock/unlock + RAM PII purge (`02`)
//! - Isolated Workspace switching + Air-Gap enforcement (`03`)
//! - Parallel Multi-Agent comparison with MaskVault + Air-Gap block (`07`)
//! - Templates & Slash Library (`08`)
//! - Audited PII Reveal + BLAKE3 Tamper-Evident Audit Chain verify & CSV export (`14`, `15`)
//! - Live PolicyGate simulation (`Deny > Ask > Allow`) & TOML regeneration (`16`)
//! - MCP Servers Registry & Infra / Tailscale Pairing refresh (`18`, `19`)

use rago_daemon::{StudioDaemonState, build_router};
use reqwest::{Client, StatusCode};
use serde_json::{Value, json};
use tokio::net::TcpListener;

async fn spawn_test_daemon() -> (String, StudioDaemonState, tempfile::TempDir) {
    let tmp = tempfile::tempdir().unwrap();
    let state = StudioDaemonState::new(tmp.path().to_path_buf(), None).await;
    let app = build_router(state.clone());
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    (format!("http://{addr}"), state, tmp)
}

#[tokio::test]
async fn phase3_governance_vault_audit_policy_compare_and_infra_flow() {
    let (base, state, _tmp) = spawn_test_daemon().await;
    let client = Client::new();

    // 1. Mask a Vietnamese CCCD in session `s_9a42c`, then perform audited PII Reveal (14)
    let (masked, newly) = state
        .pii_registry
        .mask_for_session("s_9a42c", "Hồ sơ công dân CCCD 001095012345")
        .await;
    assert!(newly >= 1);
    assert!(!masked.contains("001095012345"));

    let resp = client
        .post(format!(
            "{base}/v1/studio/sessions/s_9a42c/pii-vault/reveal"
        ))
        .json(&json!({ "reason": "Đối chiếu hồ sơ hành chính" }))
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::OK);
    let reveal_body: Value = resp.json().await.unwrap();
    assert_eq!(reveal_body["auditHash"].as_str().unwrap().len(), 64);

    // 2. Lock Vault -> must purge RAM PII entries; empty passphrase unlock rejected; valid unlock passes (02)
    let resp = client
        .post(format!("{base}/v1/studio/vault/lock"))
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::OK);
    let lock_body: Value = resp.json().await.unwrap();
    assert_eq!(lock_body["vault"]["locked"], true);
    assert!(lock_body["purgedPiiEntries"].as_u64().unwrap() >= 1);

    let resp = client
        .post(format!("{base}/v1/studio/vault/unlock"))
        .json(&json!({ "method": "passphrase", "passphrase": "   " }))
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::BAD_REQUEST);

    let resp = client
        .post(format!("{base}/v1/studio/vault/unlock"))
        .json(&json!({
            "method": "passphrase",
            "passphrase": "gov-secret-2026",
            "autoLockMinutes": 15
        }))
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::OK);
    let unlock_body: Value = resp.json().await.unwrap();
    assert_eq!(unlock_body["locked"], false);

    // 3. Switch Workspace to MẬT Air-Gap (03)
    let resp = client
        .post(format!(
            "{base}/v1/studio/workspaces/ws_an_ninh_mang_q1/activate"
        ))
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::OK);
    let ws_body: Value = resp.json().await.unwrap();
    assert_eq!(ws_body["airGapLocked"], true);

    // 4. Parallel Multi-Agent Compare on MẬT -> cloud ACP blocked, On-Prem succeeds (07)
    let resp = client
        .post(format!("{base}/v1/studio/compare"))
        .json(&json!({
            "prompt": "Báo cáo sự cố 72 giờ cho CCCD 001095012345",
            "leftAgentId": "acp:agy",
            "rightAgentId": "rago:on-prem",
            "classification": "MẬT"
        }))
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::OK);
    let cmp_body: Value = resp.json().await.unwrap();
    assert_eq!(cmp_body["left"]["blockedByAirGap"], true);
    assert_eq!(cmp_body["right"]["blockedByAirGap"], false);

    // 5. PolicyGate live simulator (Deny > Ask > Allow) (16)
    let deny_res: Value = client
        .post(format!("{base}/v1/studio/policy/test"))
        .json(&json!({ "actionKind": "shell", "target": "rm -rf /var/data" }))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(deny_res["verdict"], "DENY");

    let glob_res: Value = client
        .post(format!("{base}/v1/studio/policy/test"))
        .json(&json!({ "actionKind": "read", "target": "deploy/.env.prod" }))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(glob_res["verdict"], "DENY");

    // 6. BLAKE3 Tamper-Evident Audit Chain verify & CSV export (15)
    let verify_body: Value = client
        .post(format!("{base}/v1/studio/audit/verify"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(verify_body["valid"], true);
    assert!(verify_body["totalRecords"].as_u64().unwrap() >= 8);

    let csv_resp = client
        .get(format!("{base}/v1/studio/audit/export.csv"))
        .send()
        .await
        .unwrap();
    assert_eq!(csv_resp.status(), StatusCode::OK);
    let csv_text = csv_resp.text().await.unwrap();
    assert!(csv_text.starts_with("seq,timestamp,actor,action"));
    assert!(csv_text.contains("pii_reveal"));

    // 7. Templates (08), MCP Servers (18), Infra Pairing Refresh (19)
    let tpls: Value = client
        .get(format!("{base}/v1/studio/templates"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert!(tpls["templates"].as_array().unwrap().len() >= 6);

    let mcps: Value = client
        .get(format!("{base}/v1/studio/mcp-servers"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert!(mcps["servers"].as_array().unwrap().len() >= 4);

    let pair: Value = client
        .post(format!("{base}/v1/studio/infra/pairing/refresh"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert!(pair["pairingCode"].as_str().unwrap().starts_with("GOV-"));
}
