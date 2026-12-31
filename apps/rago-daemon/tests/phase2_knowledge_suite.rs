#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use rago_daemon::{StudioDaemonState, build_router};
use serde_json::{Value, json};
use tokio::net::TcpListener;

async fn spawn_daemon(workspace: &std::path::Path) -> String {
    let state = StudioDaemonState::new(workspace.to_path_buf(), None).await;
    let router = build_router(state);
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, router).await;
    });
    format!("http://{addr}")
}

#[tokio::test]
async fn phase2_notebooks_toc_inspector_and_ocr_queue_end_to_end() {
    let tmp = tempfile::tempdir().unwrap();
    let base = spawn_daemon(tmp.path()).await;
    let http = reqwest::Client::new();

    // 1. Notebooks Dashboard lists all 6 seeded Stitch notebooks
    let list_res: Value = http
        .get(format!("{base}/v1/studio/notebooks"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    let nbs = list_res["notebooks"].as_array().unwrap();
    assert_eq!(nbs.len(), 6);

    // 2. Update notebook policy (toggle to MẬT -> level 4)
    let patched: Value = http
        .patch(format!("{base}/v1/studio/notebooks/nb_luat_ai/policy"))
        .json(&json!({
            "classification": "MẬT",
            "dlpPolicy": {
                "maskCccd": true,
                "maskPhone": true,
                "maskMst": true,
                "maskIpKeys": true,
                "maskPersonNames": true,
                "strictGrounded": true
            }
        }))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(patched["classification"], "MẬT");
    assert_eq!(patched["classificationLevel"], 4);

    // 3. Document & Chunk Inspector returns real CompositeTocExtractor TOC + Original vs Masked PII
    let doc_view: Value = http
        .get(format!("{base}/v1/studio/docs/nghi-dinh-142-2026/inspect"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert!(
        !doc_view["tocNodes"].as_array().unwrap().is_empty(),
        "CompositeTocExtractor must extract Chương/Điều hierarchy"
    );
    let chunks = doc_view["chunks"].as_array().unwrap();
    let dieu18 = chunks
        .iter()
        .find(|c| {
            c["contentOriginal"]
                .as_str()
                .unwrap_or("")
                .contains("001092014829")
        })
        .expect("Điều 18 chunk with CCCD must exist");
    let masked = dieu18["contentMasked"].as_str().unwrap();
    assert!(
        !masked.contains("001092014829") && !masked.contains("0912345678"),
        "MaskVault + VnPiiDetectorPlugin must scrub CCCD and phone from masked chunk view: {masked}"
    );

    // 4. Upload document via OCR Ingestion Queue and inspect newly created doc
    let uploaded: Value = http
        .post(format!("{base}/v1/studio/ingestion/upload"))
        .json(&json!({
            "notebookId": "nb_luat_ai",
            "fileName": "Cong_van_Test_2026.md",
            "content": "Chương I. Quy định kiểm thử\nĐiều 1. Hồ sơ mẫu CCCD 001095012345 và SĐT 0987654321.\n",
            "enableOcr": true,
            "useGpu": true
        }))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(uploaded["stage"], "completed");
    assert_eq!(uploaded["progressPct"], 100);
    let new_doc_id = uploaded["docId"].as_str().unwrap();

    let new_view: Value = http
        .get(format!("{base}/v1/studio/docs/{new_doc_id}/inspect"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(new_view["title"], "Cong_van_Test_2026.md");

    // 5. Retry failed OCR job (`job_pl_mo`) transitions it to completed
    let retried: Value = http
        .post(format!("{base}/v1/studio/ingestion/job_pl_mo/retry"))
        .send()
        .await
        .unwrap()
        .json()
        .await
        .unwrap();
    assert_eq!(retried["stage"], "completed");
    assert_eq!(retried["progressPct"], 100);
}
