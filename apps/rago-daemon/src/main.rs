#![cfg_attr(test, allow(clippy::unwrap_used, clippy::expect_used, clippy::panic))]

use std::net::SocketAddr;
use std::path::PathBuf;
use std::sync::Arc;

use rago::gov_vn::VnPiiDetectorPlugin;
use rago::{FnPiiMasker, KbMcpServer, KnowledgeEngine, MaskVault, RunContext};
use rago_daemon::{StudioDaemonState, build_router};
use serde_json::json;
use tokio::io::BufReader;
use tokio::net::TcpListener;
use tracing_subscriber::EnvFilter;
use uuid::Uuid;

struct CliArgs {
    subcommand: Option<String>,
    local_sidecar: bool,
    bind: String,
    workspace: PathBuf,
    no_auth: bool,
}

fn parse_args() -> CliArgs {
    let mut args = std::env::args().skip(1);
    let mut subcommand = None;
    let mut local_sidecar = false;
    let mut bind = "127.0.0.1:8787".to_string();
    let mut workspace = std::env::current_dir().unwrap_or_else(|_| PathBuf::from("."));
    let mut no_auth = false;

    while let Some(arg) = args.next() {
        match arg.as_str() {
            "kb-mcp" => subcommand = Some("kb-mcp".to_string()),
            "--local" => {
                local_sidecar = true;
                bind = "127.0.0.1:0".to_string();
            }
            "--server" => {
                local_sidecar = false;
            }
            "--bind" => {
                if let Some(v) = args.next() {
                    bind = v;
                }
            }
            "--workspace" => {
                if let Some(v) = args.next() {
                    workspace = PathBuf::from(v);
                }
            }
            "--no-auth" => no_auth = true,
            _ => {}
        }
    }

    CliArgs {
        subcommand,
        local_sidecar,
        bind,
        workspace,
        no_auth,
    }
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let cli = parse_args();

    // Built-in `kb-mcp` stdio subcommand injected into external ACP agents (`session/new`)
    // with mandatory outbound PII masking via `MaskVault` + `VnPiiDetectorPlugin`.
    if cli.subcommand.as_deref() == Some("kb-mcp") {
        let engine = Arc::new(KnowledgeEngine::zero_model_in_memory());
        let mcp = KbMcpServer::new(engine).with_pii_masker(Arc::new(FnPiiMasker(|text| {
            let mut vault =
                MaskVault::new().with_plugins(vec![Arc::new(VnPiiDetectorPlugin::default())]);
            vault.mask(text)
        })));
        mcp.serve_stdio_lines(
            &RunContext::new(),
            BufReader::new(tokio::io::stdin()),
            tokio::io::stdout(),
        )
        .await?;
        return Ok(());
    }

    let filter = EnvFilter::try_from_default_env().unwrap_or_else(|_| EnvFilter::new("info"));
    tracing_subscriber::fmt()
        .with_env_filter(filter)
        .with_writer(std::io::stderr)
        .init();

    let token = if cli.no_auth {
        None
    } else {
        Some(
            std::env::var("RAGO_DAEMON_TOKEN")
                .ok()
                .filter(|s| !s.trim().is_empty())
                .unwrap_or_else(|| format!("rago_{}", Uuid::new_v4().simple())),
        )
    };

    let state = StudioDaemonState::new(cli.workspace, token.clone()).await;
    let router = build_router(state.clone());

    let addr: SocketAddr = cli.bind.parse()?;
    let listener = TcpListener::bind(addr).await?;
    let bound_addr = listener.local_addr()?;

    if cli.local_sidecar {
        // Machine-readable single-line JSON bootstrap for Flutter Desktop sidecar launcher.
        println!(
            "{}",
            json!({
                "event": "rago_daemon_ready",
                "url": format!("http://{bound_addr}"),
                "port": bound_addr.port(),
                "token": token,
                "pid": std::process::id(),
            })
        );
    } else {
        tracing::info!(
            url = %format!("http://{bound_addr}"),
            auth_enabled = token.is_some(),
            "RAGO Studio Daemon listening"
        );
    }

    let shutdown_state = state.clone();
    let (shutdown_tx, shutdown_rx) = tokio::sync::oneshot::channel::<()>();

    tokio::spawn(async move {
        wait_for_shutdown_signal().await;
        tracing::info!("Đang dừng rago-daemon (dọn tiến trình ACP & đóng kết nối)...");
        let _ = shutdown_state.execute_kill_switch().await;
        let _ = shutdown_tx.send(());

        // Bounded drain: SSE streams (like /v1/studio/approvals/stream) can keep
        // graceful shutdown alive indefinitely, so force-exit cleanly after 1.5s
        // or immediately on a second Ctrl+C.
        tokio::select! {
            _ = tokio::time::sleep(std::time::Duration::from_millis(1500)) => {}
            _ = wait_for_shutdown_signal() => {}
        }
        std::process::exit(0);
    });

    axum::serve(listener, router)
        .with_graceful_shutdown(async move {
            let _ = shutdown_rx.await;
        })
        .await?;

    Ok(())
}

async fn wait_for_shutdown_signal() {
    #[cfg(unix)]
    {
        let mut sigterm =
            tokio::signal::unix::signal(tokio::signal::unix::SignalKind::terminate()).ok();
        tokio::select! {
            _ = tokio::signal::ctrl_c() => {}
            _ = async {
                if let Some(ref mut s) = sigterm {
                    s.recv().await;
                } else {
                    std::future::pending::<()>().await;
                }
            } => {}
        }
    }
    #[cfg(not(unix))]
    {
        let _ = tokio::signal::ctrl_c().await;
    }
}
