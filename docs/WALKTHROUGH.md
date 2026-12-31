# Walkthrough — RAGO Studio Desktop & Mobile (24 / 24 Screens + Production Hardening)

## 1. Hoàn thành 24 / 24 Màn hình từ Stitch Project `GovAgent-Studio-24`
- Toàn bộ 24 file HTML gốc tại [`design/stitch/screens/`](../design/stitch/screens/) (`01`–`24`).
- Tài liệu Design System & Sitemap: [STITCH_DESIGN_SYSTEM.md](../design/stitch/STITCH_DESIGN_SYSTEM.md), [SITE.md](../design/stitch/SITE.md), [DESIGN.md](../design/stitch/DESIGN.md), [motion-preview.html](../design/stitch/motion-preview.html).

## 2. Rust Daemon (`apps/rago-daemon`) — Zero-Trust Control Plane + Atomic Disk Persistence
- **ACP v1 Bridge & Zero-Trust Adapter:** [bridge.rs](../apps/rago-daemon/src/acp/bridge.rs), [manager.rs](../apps/rago-daemon/src/acp/manager.rs), [member_adapter.rs](../apps/rago-daemon/src/acp/member_adapter.rs), [protocol.rs](../apps/rago-daemon/src/acp/protocol.rs).
- **HITL Approval Hub, Unified Diff & PII MaskVault:** [approvals.rs](../apps/rago-daemon/src/approvals.rs), [diff.rs](../apps/rago-daemon/src/diff.rs), [pii_store.rs](../apps/rago-daemon/src/pii_store.rs).
- **Local Knowledge Base, Chunk Inspector & OCR Queue:** [knowledge_service.rs](../apps/rago-daemon/src/knowledge_service.rs).
- **Governance, BLAKE3 Audit Hash-Chain, PolicyGate & Atomic Disk Persistence:** [governance_service.rs](../apps/rago-daemon/src/governance_service.rs), [persistence.rs](../apps/rago-daemon/src/persistence.rs), [routes.rs](../apps/rago-daemon/src/routes.rs), [main.rs](../apps/rago-daemon/src/main.rs).
  - Lưu bền vững qua `write-temp + rename` xuống `<workspace>/.rago/studio/governance_state.json` và xuất file cấu hình thật `policygate.toml`.
  - Mật khẩu chính kho (`POST /v1/studio/vault/set-passphrase` & `POST /v1/studio/vault/unlock`) băm bằng **salted stretched BLAKE3 (4096 vòng)**, so sánh constant-time, không lưu plaintext trên đĩa.
  - Kiểm định vượt qua khởi động lại daemon: [persistence_suite.rs](../apps/rago-daemon/tests/persistence_suite.rs).

## 3. Flutter Đa nền tảng (`apps/rago-app`) — Apple Liquid Glass + Live Sync & Export
- **Apple Liquid Glass System (Light + Dark + `lowPowerMode`):** [liquid_glass.dart](../apps/rago-app/lib/app/widgets/liquid_glass.dart), [studio_theme.dart](../apps/rago-app/lib/app/theme/studio_theme.dart), [studio_tokens.dart](../apps/rago-app/lib/app/theme/studio_tokens.dart), [luminous_motion.dart](../apps/rago-app/lib/app/widgets/luminous_motion.dart).
- **Desktop Persistent macOS Tahoe Shell (`01`–`19` + `60fps`):** [studio_desktop_shell.dart](../apps/rago-app/lib/app/layout/studio_desktop_shell.dart), [main.dart](../apps/rago-app/lib/main.dart).
- **Mobile iOS 26 Liquid Glass Companion (`20`–`24`):**
  - `20`, `21`: [mobile_companion_shell.dart](../apps/rago-app/lib/features/mobile/mobile_companion_shell.dart)
  - `22`: [mobile_notebooks_reader_view.dart](../apps/rago-app/lib/features/mobile/mobile_notebooks_reader_view.dart)
  - `23`: [mobile_quick_capture_view.dart](../apps/rago-app/lib/features/mobile/mobile_quick_capture_view.dart)
  - `24`: [mobile_connection_lock_view.dart](../apps/rago-app/lib/features/mobile/mobile_connection_lock_view.dart)
- **Desktop Sidecar Launcher, Live HITL SSE & Real CSV Export:** [daemon_sidecar.dart](../apps/rago-app/lib/core/daemon/daemon_sidecar.dart), [file_export.dart](../apps/rago-app/lib/core/daemon/file_export.dart), [studio_api_client.dart](../apps/rago-app/lib/core/daemon/studio_api_client.dart), [studio_providers.dart](../apps/rago-app/lib/core/daemon/studio_providers.dart), [governance_providers.dart](../apps/rago-app/lib/core/daemon/governance_providers.dart).

## 4. CI/CD Đa nền tảng (GitHub Actions)
- [ci.yml](../.github/workflows/ci.yml): tự động chạy Rust (`fmt + clippy + test`) và Flutter (`analyze + test + build web`) trên mỗi push/PR.
- [release-studio.yml](../.github/workflows/release-studio.yml): đóng gói tự động **macOS `.app`**, **Windows `.exe`**, **Linux bundle** (kèm nhúng sẵn binary `rago-daemon` sidecar), **Android `.apk`** và **Web bundle** khi gắn tag `v*` hoặc bấm `Run workflow`.

## 5. Kết quả Kiểm định
- **Rust Workspace:** `cargo fmt --all --check`, `cargo clippy --workspace --all-targets -- -D warnings` (0 warnings), `cargo test --workspace` — **29 / 29 PASS**.
- **Flutter App:** `flutter analyze` (**No issues found!**), `flutter test` ([agui_and_ui_test.dart](../apps/rago-app/test/agui_and_ui_test.dart)) — **10 / 10 PASS**, `flutter build web --no-wasm-dry-run` — **`✓ Built build/web`**.
