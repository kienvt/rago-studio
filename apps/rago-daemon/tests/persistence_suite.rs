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

#[tokio::test]
async fn workspace_binds_real_local_directory_and_lists_active_files() {
    let base_tmp = tempfile::tempdir().unwrap();
    let project_a = tempfile::tempdir().unwrap();
    let project_b = tempfile::tempdir().unwrap();
    std::fs::write(project_a.path().join("README_A.md"), "# Project A").unwrap();
    std::fs::create_dir(project_a.path().join("src")).unwrap();
    std::fs::write(project_b.path().join("Cargo_B.toml"), "[package]").unwrap();

    let base = spawn_on_dir(base_tmp.path()).await;
    let client = Client::new();

    // 1. Non-existent rootPath without createDirIfMissing must fail with 400
    let bad = client
        .post(format!("{base}/v1/studio/workspaces"))
        .json(&json!({
            "name": "Invalid Folder",
            "agency": "Test",
            "classification": "NỘI BỘ",
            "rootPath": "/definitely/does/not/exist/rago-xyz"
        }))
        .send()
        .await
        .unwrap();
    assert_eq!(bad.status(), StatusCode::BAD_REQUEST);

    // 2. Create workspace bound to real project_a directory
    let created: Value = client
        .post(format!("{base}/v1/studio/workspaces"))
        .json(&json!({
            "name": "Dự án A thực tế",
            "agency": "Cục CĐS",
            "classification": "NỘI BỘ",
            "rootPath": project_a.path().display().to_string()
        }))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    let ws_id = created["id"].as_str().unwrap().to_string();

    // 3. Activate workspace -> bootstrap & active/files reflect project_a
    let act = client
        .post(format!("{base}/v1/studio/workspaces/{ws_id}/activate"))
        .send()
        .await
        .unwrap();
    assert_eq!(act.status(), StatusCode::OK);

    let files_a: Value = client
        .get(format!("{base}/v1/studio/workspaces/active/files"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(files_a["exists"], true);
    let names_a: Vec<&str> = files_a["entries"]
        .as_array()
        .unwrap()
        .iter()
        .filter_map(|e| e["name"].as_str())
        .collect();
    assert!(names_a.contains(&"README_A.md"));
    assert!(names_a.contains(&"src"));

    // 4. Rebind workspace root to project_b via PATCH /root -> active/files updates immediately
    let rebind = client
        .patch(format!("{base}/v1/studio/workspaces/{ws_id}/root"))
        .json(&json!({ "rootPath": project_b.path().display().to_string() }))
        .send()
        .await
        .unwrap();
    assert_eq!(rebind.status(), StatusCode::OK);

    let files_b: Value = client
        .get(format!("{base}/v1/studio/workspaces/active/files"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    let names_b: Vec<&str> = files_b["entries"]
        .as_array()
        .unwrap()
        .iter()
        .filter_map(|e| e["name"].as_str())
        .collect();
    assert!(names_b.contains(&"Cargo_B.toml"));
    assert!(!names_b.contains(&"README_A.md"));

    // 5. Subdirectory browsing & Markdown/Document reading + PolicyGate/WorkspaceJail enforcement
    std::fs::create_dir(project_b.path().join("docs")).unwrap();
    std::fs::write(
        project_b.path().join("docs").join("GUIDE.md"),
        "# Hướng dẫn triển khai\n\nHồ sơ CCCD 001095012345 thuộc phạm vi nội bộ.\n",
    )
    .unwrap();
    std::fs::write(project_b.path().join(".env"), "API_KEY=super_secret").unwrap();

    let sub: Value = client
        .get(format!(
            "{base}/v1/studio/workspaces/active/files?path=docs"
        ))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(sub["currentPath"], "docs");
    assert_eq!(sub["parentPath"], "");
    assert_eq!(sub["entries"][0]["relativePath"], "docs/GUIDE.md");
    assert_eq!(sub["entries"][0]["extension"], "md");

    let doc: Value = client
        .get(format!(
            "{base}/v1/studio/workspaces/active/file?path=docs/GUIDE.md"
        ))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(doc["kind"], "markdown");
    assert!(
        doc["content"]
            .as_str()
            .unwrap()
            .contains("# Hướng dẫn triển khai")
    );
    assert!(
        !doc["maskedContent"]
            .as_str()
            .unwrap()
            .contains("001095012345")
    );

    // Path traversal MUST be rejected by WorkspaceJail
    let escape = client
        .get(format!(
            "{base}/v1/studio/workspaces/active/file?path=../../etc/passwd"
        ))
        .send()
        .await
        .unwrap();
    assert!(escape.status().is_client_error());

    // PolicyGate glob blocklist (.env) MUST be rejected with 403 Forbidden
    let env_blocked = client
        .get(format!("{base}/v1/studio/workspaces/active/file?path=.env"))
        .send()
        .await
        .unwrap();
    assert_eq!(env_blocked.status(), StatusCode::FORBIDDEN);

    // 6. Skills & Plugins discovery + Default Permission Mode update
    let skill_dir = project_b
        .path()
        .join(".rago")
        .join("skills")
        .join("vn-legal-review");
    std::fs::create_dir_all(&skill_dir).unwrap();
    std::fs::write(
        skill_dir.join("SKILL.md"),
        "---\nname: vn-legal-review\ndescription: Rà soát văn bản pháp quy theo NĐ 30/2020\n---\n\n# Quy trình\nKiểm tra trích dẫn.\n",
    )
    .unwrap();

    let sp: Value = client
        .get(format!("{base}/v1/studio/skills-plugins"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(sp["defaultPermissionMode"], "default");
    assert!(
        sp["skills"]
            .as_array()
            .unwrap()
            .iter()
            .any(|s| s["name"] == "vn-legal-review" && s["scope"] == "workspace")
    );
    assert!(sp["plugins"].as_array().unwrap().len() >= 5);

    let toggled: Value = client
        .post(format!(
            "{base}/v1/studio/skills/workspace:vn-legal-review/toggle"
        ))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(toggled["enabled"], true);

    let perm_res: Value = client
        .put(format!("{base}/v1/studio/permissions/default"))
        .json(&json!({ "permissionMode": "auto" }))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(perm_res["defaultPermissionMode"], "auto");
}
