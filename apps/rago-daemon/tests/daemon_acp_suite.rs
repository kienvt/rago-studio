#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::sync::Arc;
use std::time::Duration;

use rago::{AgUiMessage, RunAgentInput};
use rago_daemon::acp::{
    AcpBridgeClient, AcpClientCapabilities, AcpContentBlock, AcpFsCapabilities, AcpSessionEvent,
    StudioAcpHost,
};
use rago_daemon::{
    ApprovalActionKind, ApprovalRiskLevel, PendingApprovalHub, PendingApprovalItem,
    StudioApprovalDecision, StudioDaemonState, build_router,
};
use serde_json::{Value, json};
use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::net::TcpListener;

async fn spawn_test_daemon(
    workspace: &std::path::Path,
    token: Option<String>,
) -> (String, StudioDaemonState) {
    let state = StudioDaemonState::new(workspace.to_path_buf(), token).await;
    let router = build_router(state.clone());
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, router).await;
    });
    (format!("http://{addr}"), state)
}

#[tokio::test]
async fn acp_bidirectional_fs_diff_hitl_and_plan_updates() {
    let tmp = tempfile::tempdir().unwrap();
    let target_file = tmp.path().join("policy.toml");
    tokio::fs::write(&target_file, "mode = \"cloud\"\n")
        .await
        .unwrap();

    let approvals = PendingApprovalHub::new();
    let host = Arc::new(
        StudioAcpHost::new(
            "agy",
            "sess_acp_1",
            tmp.path().to_path_buf(),
            approvals.clone(),
        )
        .unwrap()
        .with_approval_timeout(Duration::from_secs(5)),
    );

    let (client_io, server_io) = tokio::io::duplex(64 * 1024);
    let (client_read, client_write) = tokio::io::split(client_io);
    let (server_read, mut server_write) = tokio::io::split(server_io);

    let client = AcpBridgeClient::from_io(BufReader::new(client_read), client_write, host);

    // Mock external ACP agent exercising initialize, session/new, Plan, fs/read,
    // path-traversal rejection, fs/write_text_file (HITL + Unified Diff), and
    // spec-compliant session/request_permission (options/optionId).
    let server_task = tokio::spawn(async move {
        let mut reader = BufReader::new(server_read);
        let mut line = String::new();
        let mut saw_traversal_error = false;
        let mut saw_selected_option = false;

        loop {
            line.clear();
            let n = reader.read_line(&mut line).await.unwrap();
            if n == 0 {
                break;
            }
            let msg: Value = serde_json::from_str(line.trim()).unwrap();
            let id = msg.get("id").cloned().unwrap_or(Value::Null);
            let method = msg.get("method").and_then(Value::as_str).unwrap_or("");

            match method {
                "initialize" => {
                    let resp = json!({
                        "jsonrpc": "2.0",
                        "id": id,
                        "result": {
                            "protocolVersion": 1,
                            "agentInfo": { "name": "mock-agy-acp", "version": "1.0.0" },
                            "agentCapabilities": { "loadSession": true, "streaming": true }
                        }
                    });
                    server_write
                        .write_all(format!("{resp}\n").as_bytes())
                        .await
                        .unwrap();
                }
                "session/new" => {
                    let resp = json!({
                        "jsonrpc": "2.0",
                        "id": id,
                        "result": { "sessionId": "acp_sess_42" }
                    });
                    server_write
                        .write_all(format!("{resp}\n").as_bytes())
                        .await
                        .unwrap();
                }
                "session/prompt" => {
                    // 1. Emit Plan update
                    let plan_evt = json!({
                        "jsonrpc": "2.0",
                        "method": "session/update",
                        "params": {
                            "sessionId": "acp_sess_42",
                            "update": {
                                "sessionUpdate": "plan",
                                "entries": [
                                    { "content": "Đọc policy.toml", "status": "completed" },
                                    { "content": "Đề xuất cập nhật air_gapped", "status": "in_progress" }
                                ]
                            }
                        }
                    });
                    server_write
                        .write_all(format!("{plan_evt}\n").as_bytes())
                        .await
                        .unwrap();

                    // 2. Call client fs/read_text_file (valid)
                    server_write
                        .write_all(
                            format!(
                                "{}\n",
                                json!({
                                    "jsonrpc": "2.0",
                                    "id": 9001,
                                    "method": "fs/read_text_file",
                                    "params": { "sessionId": "acp_sess_42", "path": "policy.toml" }
                                })
                            )
                            .as_bytes(),
                        )
                        .await
                        .unwrap();
                    line.clear();
                    reader.read_line(&mut line).await.unwrap();
                    let read_resp: Value = serde_json::from_str(line.trim()).unwrap();
                    assert!(
                        read_resp["result"]["content"]
                            .as_str()
                            .unwrap()
                            .contains("mode = \"cloud\"")
                    );

                    // 3. Attempt path traversal escape (MUST be denied by WorkspaceJail)
                    server_write
                        .write_all(
                            format!(
                                "{}\n",
                                json!({
                                    "jsonrpc": "2.0",
                                    "id": 9002,
                                    "method": "fs/read_text_file",
                                    "params": { "sessionId": "acp_sess_42", "path": "../../etc/passwd" }
                                })
                            )
                            .as_bytes(),
                        )
                        .await
                        .unwrap();
                    line.clear();
                    reader.read_line(&mut line).await.unwrap();
                    let esc_resp: Value = serde_json::from_str(line.trim()).unwrap();
                    if esc_resp.get("error").is_some() {
                        saw_traversal_error = true;
                    }

                    // 4. Call client fs/write_text_file (waits for HITL Unified Diff approval)
                    server_write
                        .write_all(
                            format!(
                                "{}\n",
                                json!({
                                    "jsonrpc": "2.0",
                                    "id": 9003,
                                    "method": "fs/write_text_file",
                                    "params": {
                                        "sessionId": "acp_sess_42",
                                        "path": "policy.toml",
                                        "content": "mode = \"air_gapped\"\n"
                                    }
                                })
                            )
                            .as_bytes(),
                        )
                        .await
                        .unwrap();
                    line.clear();
                    reader.read_line(&mut line).await.unwrap();
                    let write_resp: Value = serde_json::from_str(line.trim()).unwrap();
                    assert!(write_resp.get("error").is_none());

                    // 5. Call spec-compliant session/request_permission with options
                    server_write
                        .write_all(
                            format!(
                                "{}\n",
                                json!({
                                    "jsonrpc": "2.0",
                                    "id": 9004,
                                    "method": "session/request_permission",
                                    "params": {
                                        "sessionId": "acp_sess_42",
                                        "toolCall": { "toolCallId": "tc_1", "title": "Chạy cargo test" },
                                        "options": [
                                            { "optionId": "opt_allow_1", "name": "Cho phép 1 lần", "kind": "allow_once" },
                                            { "optionId": "opt_deny_1", "name": "Từ chối", "kind": "reject_once" }
                                        ]
                                    }
                                })
                            )
                            .as_bytes(),
                        )
                        .await
                        .unwrap();
                    line.clear();
                    reader.read_line(&mut line).await.unwrap();
                    let perm_resp: Value = serde_json::from_str(line.trim()).unwrap();
                    if perm_resp["result"]["outcome"]["outcome"] == "selected"
                        && perm_resp["result"]["outcome"]["optionId"] == "opt_allow_1"
                    {
                        saw_selected_option = true;
                    }

                    // 6. Emit final text chunk & finish prompt
                    server_write
                        .write_all(
                            format!(
                                "{}\n",
                                json!({
                                    "jsonrpc": "2.0",
                                    "method": "session/update",
                                    "params": {
                                        "sessionId": "acp_sess_42",
                                        "update": {
                                            "sessionUpdate": "agent_message_chunk",
                                            "content": { "type": "text", "text": "Đã cập nhật policy.toml thành công." }
                                        }
                                    }
                                })
                            )
                            .as_bytes(),
                        )
                        .await
                        .unwrap();

                    server_write
                        .write_all(
                            format!(
                                "{}\n",
                                json!({
                                    "jsonrpc": "2.0",
                                    "id": id,
                                    "result": { "stopReason": "end_turn" }
                                })
                            )
                            .as_bytes(),
                        )
                        .await
                        .unwrap();
                    break;
                }
                _ => {}
            }
        }
        (saw_traversal_error, saw_selected_option)
    });

    // Simulate Desktop/Mobile reviewer approving both requests from PendingApprovalHub
    let hub_reviewer = approvals.clone();
    let reviewer_task = tokio::spawn(async move {
        let mut rx = hub_reviewer.subscribe();
        let mut saw_diff = false;
        let mut approved_count = 0usize;
        while let Ok(evt) = tokio::time::timeout(Duration::from_secs(5), rx.recv()).await {
            if let Ok(rago_daemon::ApprovalStreamEvent::Created { approval }) = evt {
                if let Some(diff) = &approval.diff_preview
                    && diff.unified_diff.contains("+mode = \"air_gapped\"")
                {
                    saw_diff = true;
                }
                let res = hub_reviewer
                    .decide(
                        &approval.id,
                        StudioApprovalDecision::AllowOnce,
                        None,
                        None,
                        "mobile_companion",
                    )
                    .await;
                assert!(res.is_some());
                approved_count += 1;
                if approved_count >= 2 {
                    break;
                }
            }
        }
        saw_diff
    });

    let init = client
        .initialize(AcpClientCapabilities {
            fs: AcpFsCapabilities {
                read_text_file: true,
                write_text_file: true,
            },
            terminal: true,
        })
        .await
        .unwrap();
    assert_eq!(init.agent_info.name, "mock-agy-acp");

    let sess = client
        .session_new(tmp.path().display().to_string(), vec![])
        .await
        .unwrap();
    assert_eq!(sess.session_id, "acp_sess_42");

    let mut sub = client.subscribe_session(&sess.session_id).await;
    let prompt_res = client
        .session_prompt(
            &sess.session_id,
            vec![AcpContentBlock::Text {
                text: "Chuyển chế độ sang air_gapped".to_string(),
            }],
        )
        .await
        .unwrap();
    assert_eq!(prompt_res.stop_reason, "end_turn");

    let mut saw_plan = false;
    let mut saw_text = false;
    while let Ok(evt) = sub.try_recv() {
        match evt {
            AcpSessionEvent::Plan { entries } if entries.len() == 2 => saw_plan = true,
            AcpSessionEvent::Run(rago::RunEvent::TextDelta { text })
                if text.contains("policy.toml") =>
            {
                saw_text = true
            }
            _ => {}
        }
    }
    assert!(saw_plan, "Plan update must not be dropped");
    assert!(saw_text, "Message chunk must stream through");

    let (saw_traversal_error, saw_selected_option) = server_task.await.unwrap();
    let saw_diff = reviewer_task.await.unwrap();
    assert!(
        saw_traversal_error,
        "WorkspaceJail must block path traversal"
    );
    assert!(
        saw_selected_option,
        "Spec-compliant permission response must return selected optionId"
    );
    assert!(
        saw_diff,
        "fs/write_text_file must provide Unified Diff preview"
    );

    let updated = tokio::fs::read_to_string(&target_file).await.unwrap();
    assert_eq!(updated, "mode = \"air_gapped\"\n");
}

#[tokio::test]
async fn air_gap_blocks_cloud_acp_on_secret_and_agui_masks_vn_pii() {
    let tmp = tempfile::tempdir().unwrap();
    let token = "test_secret_token".to_string();
    let (base_url, state) = spawn_test_daemon(tmp.path(), Some(token.clone())).await;
    let http = reqwest::Client::new();

    // 1. Unauthorized call rejected
    let unauth = http
        .get(format!("{base_url}/v1/studio/bootstrap"))
        .send()
        .await
        .unwrap();
    assert_eq!(unauth.status(), reqwest::StatusCode::UNAUTHORIZED);

    // 2. Cloud ACP agent (`acp:agy`) MUST be blocked on `MẬT` (Level4Secret) classification!
    let secret_req = RunAgentInput {
        thread_id: "thr_secret".to_string(),
        run_id: "run_secret".to_string(),
        state: json!({}),
        messages: vec![AgUiMessage::user("m1", "Phân tích dữ liệu mật")],
        tools: vec![],
        context: vec![],
        forwarded_props: json!({
            "agentId": "acp:agy",
            "classification": "MẬT"
        }),
        resume: None,
    };
    let denied = http
        .post(format!("{base_url}/v1/ag-ui"))
        .bearer_auth(&token)
        .json(&secret_req)
        .send()
        .await
        .unwrap();
    assert_eq!(denied.status(), reqwest::StatusCode::FORBIDDEN);

    // 3. On-Prem local agent succeeds on AG-UI SSE and masks Vietnamese CCCD/Phone PII
    let local_req = RunAgentInput {
        thread_id: "thr_local_pii".to_string(),
        run_id: "run_local_pii".to_string(),
        state: json!({}),
        messages: vec![AgUiMessage::user(
            "m1",
            "Kiểm tra Điều 24 cho số điện thoại 0912345678 và CCCD 001095012345",
        )],
        tools: vec![],
        context: vec![],
        forwarded_props: json!({
            "agentId": "rago:on-prem",
            "classification": "NỘI BỘ"
        }),
        resume: None,
    };
    let sse_resp = http
        .post(format!("{base_url}/v1/ag-ui"))
        .bearer_auth(&token)
        .json(&local_req)
        .send()
        .await
        .unwrap();
    assert_eq!(sse_resp.status(), reqwest::StatusCode::OK);
    let body = sse_resp.text().await.unwrap();
    assert!(body.contains("RUN_STARTED"));
    assert!(body.contains("TEXT_MESSAGE_CONTENT"));
    assert!(body.contains("RUN_FINISHED"));

    let pii_resp: Value = http
        .get(format!(
            "{base_url}/v1/studio/sessions/thr_local_pii/pii-vault"
        ))
        .bearer_auth(&token)
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert!(
        pii_resp["count"].as_u64().unwrap_or(0) >= 1,
        "VN PII must be recorded in Live Session PII Vault"
    );

    // 4. Atomic once approval resolution & Remote Kill Switch
    let (apr_id, _rx) = state
        .approvals
        .register(PendingApprovalItem {
            id: String::new(),
            session_id: "thr_local_pii".to_string(),
            agent_id: "acp:pi-acp".to_string(),
            tool_call_id: "tc_shell".to_string(),
            action_kind: ApprovalActionKind::ExecTerminal,
            tool_name: "terminal/create".to_string(),
            title: "Chạy lệnh kiểm tra".to_string(),
            summary: "ls -la".to_string(),
            policy_notice: "PolicyGate".to_string(),
            risk_level: ApprovalRiskLevel::High,
            command_preview: Some("ls -la".to_string()),
            diff_preview: None,
            options: vec![],
            created_at: chrono::Utc::now(),
        })
        .await;

    let first = http
        .post(format!("{base_url}/v1/studio/approvals/{apr_id}/decide"))
        .bearer_auth(&token)
        .json(&json!({ "decision": "allow_once", "decidedBy": "mobile" }))
        .send()
        .await
        .unwrap();
    assert_eq!(first.status(), reqwest::StatusCode::OK);

    // Second concurrent decision MUST return 404 (atomic once!)
    let second = http
        .post(format!("{base_url}/v1/studio/approvals/{apr_id}/decide"))
        .bearer_auth(&token)
        .json(&json!({ "decision": "deny", "decidedBy": "desktop" }))
        .send()
        .await
        .unwrap();
    assert_eq!(second.status(), reqwest::StatusCode::NOT_FOUND);

    // Remote Kill Switch purges all PII vaults cleanly
    let kill: Value = http
        .post(format!("{base_url}/v1/studio/kill-switch"))
        .bearer_auth(&token)
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert!(kill["purgedPiiEntries"].as_u64().unwrap_or(0) >= 1);
}
