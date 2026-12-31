#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

//! Production Persistence & Vault Passphrase Verification Tests:
//! Verifies that Workspaces, PolicyGate TOML, BLAKE3 Audit Hash-Chain, and salted
//! BLAKE3 Vault passphrases survive a complete `StudioDaemonState` restart on disk.

use rago_daemon::{StudioDaemonState, build_router};
use reqwest::{Client, StatusCode};
use serde_json::{Value, json};
use tokio::net::TcpListener;

async fn spawn_on_dir(dir: &std::path::Path) -> String {
    let state = StudioDaemonState::new(dir.to_path_buf(), None).await;
    let app = build_router(state);
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    format!("http://{addr}")
}

#[tokio::test]
async fn daemon_persists_policygate_toml_workspaces_audit_chain_and_vault_passphrase_across_restarts()
 {
    let tmp = tempfile::tempdir().unwrap();
    let client = Client::new();

    // --- Boot #1: set passphrase, create workspace, update PolicyGate, lock vault ---
    let base1 = spawn_on_dir(tmp.path()).await;

    let resp = client
        .post(format!("{base1}/v1/studio/vault/set-passphrase"))
        .json(&json!({ "newPassphrase": "vn-gov-sovereign-2026" }))
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::OK);

    let resp = client
        .post(format!("{base1}/v1/studio/workspaces"))
        .json(&json!({
            "name": "Đề án CSDL Quốc gia 2026",
            "agency": "Cục C06",
            "classification": "MẬT"
        }))
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::CREATED);

    let mut policy: Value = client
        .get(format!("{base1}/v1/studio/policy"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    policy["globBlocklist"]
        .as_array_mut()
        .unwrap()
        .push(json!("**/*.p12"));
    let resp = client
        .put(format!("{base1}/v1/studio/policy"))
        .json(&policy)
        .send()
        .await
        .unwrap();
    assert_eq!(resp.status(), StatusCode::OK);

    // Check real `policygate.toml` and `governance_state.json` exist on disk (no plaintext passphrase!)
    let studio_dir = tmp.path().join(".rago").join("studio");
    let toml_text = std::fs::read_to_string(studio_dir.join("policygate.toml")).unwrap();
    assert!(toml_text.contains("**/*.p12"));
    let raw_json = std::fs::read_to_string(studio_dir.join("governance_state.json")).unwrap();
    assert!(!raw_json.contains("vn-gov-sovereign-2026"));

    // --- Boot #2: brand new StudioDaemonState pointing to SAME workspace dir ---
    let base2 = spawn_on_dir(tmp.path()).await;

    // 1. Wrong passphrase MUST be rejected with 401 UNAUTHORIZED
    let bad = client
        .post(format!("{base2}/v1/studio/vault/unlock"))
        .json(&json!({ "method": "passphrase", "passphrase": "wrong-password" }))
        .send()
        .await
        .unwrap();
    assert_eq!(bad.status(), StatusCode::UNAUTHORIZED);

    // 2. Correct passphrase unlocks cleanly
    let ok = client
        .post(format!("{base2}/v1/studio/vault/unlock"))
        .json(&json!({ "method": "passphrase", "passphrase": "vn-gov-sovereign-2026" }))
        .send()
        .await
        .unwrap();
    assert_eq!(ok.status(), StatusCode::OK);

    // 3. Created Workspace and updated PolicyGate glob survived restart
    let ws: Value = client
        .get(format!("{base2}/v1/studio/workspaces"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert!(
        ws["workspaces"]
            .as_array()
            .unwrap()
            .iter()
            .any(|w| w["name"] == "Đề án CSDL Quốc gia 2026")
    );

    let pol2: Value = client
        .get(format!("{base2}/v1/studio/policy"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert!(pol2["policyToml"].as_str().unwrap().contains("**/*.p12"));

    // 4. BLAKE3 audit chain survived restart AND remains cryptographically valid!
    let verify: Value = client
        .post(format!("{base2}/v1/studio/audit/verify"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(verify["valid"], true);
    assert!(verify["totalRecords"].as_u64().unwrap() >= 9);
}
