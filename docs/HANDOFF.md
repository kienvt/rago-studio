# RAGO Studio — Developer & AI Agent Handoff Guide

Tài liệu bàn giao nhanh để tiếp tục phát triển **RAGO Studio** trên bất kỳ máy tính nào (macOS / Windows / Linux) mà không mất ngữ cảnh.

> **Cách dùng với AI Agent trên máy mới:**
> Sau khi `git clone` / `git pull`, chỉ cần nhắn:
> *"Đọc `docs/HANDOFF.md` và `docs/WALKTHROUGH.md` rồi tiếp tục làm hạng mục X."*

---

## 1. Trạng thái Hiện tại (Đã hoàn thành 100% Phases 1–4 + Production Hardening)

| Hạng mục | Trạng thái | Đường dẫn chính |
| --- | --- | --- |
| **Stitch Reference (`GovAgent-Studio-24`)** | 24 / 24 HTML đã tải (`projects/14782853354913484199`) | [`design/stitch/screens/`](../design/stitch/screens/) |
| **Rust Daemon (`rago-daemon`)** | Hoàn thành (ACP v1 Bridge, AG-UI 1.0 SSE, Knowledge/OCR, Governance, BLAKE3 Audit, PolicyGate, Atomic Disk Persistence, Salted BLAKE3 Vault Auth) | [`apps/rago-daemon/`](../apps/rago-daemon/) |
| **Flutter App (`rago-app`)** | 24 / 24 màn hình, **Apple Liquid Glass (Light + Dark + `lowPowerMode`)**, 6 hiệu ứng 60fps, Persistent macOS Tahoe Shell, iOS 26 Floating Glass Mobile Companion, Sidecar Launcher, Live HITL SSE, Real CSV Export | [`apps/rago-app/`](../apps/rago-app/) |
| **CI/CD Đa nền tảng** | Rust + Flutter CI & Release workflow cho macOS, Windows, Linux, Android, Web | [`.github/workflows/`](../.github/workflows/) |

---

## 2. Thiết lập & Chạy nhanh trên Máy mới

### Yêu cầu môi trường
- **Rust stable** (edition 2024, khuyến nghị `>= 1.88`)
- **Flutter SDK** (`>= 3.27` / Dart `>= 3.6`, đã kiểm định trên Flutter `3.50.1` / Dart `3.14.0`)
- *(Tùy chọn cho native builds)*: Xcode + CocoaPods (macOS/iOS), Android SDK `cmdline-tools` (Android), Visual Studio C++ (Windows), GTK3 dev libs (Linux).

### Chạy ứng dụng ngay (2 terminal)

**Terminal 1 — Khởi chạy Rust Daemon (`rago-daemon`):**
```bash
cargo run -p rago-daemon -- --bind 127.0.0.1:8787 --no-auth
```
*(Chế độ sidecar cho Desktop native: `cargo run -p rago-daemon -- --local` — in JSON `rago_daemon_ready` kèm ephemeral port & bearer token.)*

**Terminal 2 — Khởi chạy Flutter UI (Chrome / macOS / Windows / Linux):**
```bash
cd apps/rago-app
flutter pub get
flutter run -d chrome      # hoặc: -d macos / -d windows / -d linux
```

### Lệnh kiểm định bắt buộc trước mỗi commit
```bash
# Rust workspace (lưu ý: workspace deny unwrap_used, expect_used, panic ở non-test code)
cargo fmt --all --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace

# Flutter app
cd apps/rago-app
flutter analyze
flutter test
flutter build web --no-wasm-dry-run
```

---

## 3. Các Quy ước Kiến trúc & Thiết kế Quan trọng

1. **Design System:** **Apple Liquid Glass (macOS Tahoe / iOS 26)** kết hợp sắc thương hiệu **Civic Sovereign (`#0060AF` Xanh MobiFone • `#E31837` Đỏ Son • `#F5B700` Vàng Sao • `#712AE2` PII Violet)**, hỗ trợ đầy đủ **Light & Dark Mode** và tự tắt GPU `BackdropFilter` khi bật `lowPowerMode` (`⚡`).
   - Core widgets: [`apps/rago-app/lib/app/widgets/liquid_glass.dart`](../apps/rago-app/lib/app/widgets/liquid_glass.dart) & [`luminous_motion.dart`](../apps/rago-app/lib/app/widgets/luminous_motion.dart).
   - Theme & Input anti-flicker (`hoverColor: Colors.transparent`): [`studio_theme.dart`](../apps/rago-app/lib/app/theme/studio_theme.dart).
2. **Desktop Shell Architecture:** Mọi màn hình Desktop (`04`–`19` + `60fps`) đều nằm trong [`StudioDesktopShell`](../apps/rago-app/lib/app/layout/studio_desktop_shell.dart) (Floating Top Bar + Floating 5-section Left Rail); chỉ Flow 1 (`01`, `02`, `03`) và Mobile Preview chạy full-screen.
3. **Rust Lints:** Root [`Cargo.toml`](../Cargo.toml) áp `unwrap_used = "deny"`, `expect_used = "deny"`, `panic = "deny"`. Không dùng `.unwrap()` / `.expect()` trong non-test code.
4. **Dữ liệu bền vững:** Daemon lưu tại `<workspace>/.rago/studio/governance_state.json` và `<workspace>/.rago/studio/policygate.toml`.
5. **Stitch MCP Reference:** Nếu cần tải/cập nhật thêm màn hình từ Stitch:
   - `projectId`: `14782853354913484199`
   - `designSystemId`: `assets/66084732fab04a6db7df02bd2e7a50be`

---

## 4. Backlog Triển khai Tiếp theo (Production & Post-24)

1. **Chọn tệp & Camera thật trên Flutter (`12`, `23`):** Tích hợp `file_picker` / `image_picker` gửi multipart lên `rago-daemon` + worker **VietOCR / PaddleOCR / `pdftotext`** và gọi GPU Embedding API (`bge-m3-vi`).
2. **Đồng bộ khởi tạo 2 chiều (`GET` hydrate) & SQLCipher thật:** Nạp đầy đủ state ban đầu của Phase 3 từ `rago-daemon` khi mở app; nâng cấp `governance_state.json` + `KnowledgeEngine` sang SQLite/SQLCipher mã hóa toàn bộ file `.db`.
3. **Native Mobile Hardware (`24`):** Nối `local_auth` (FaceID / Vân tay thật) và `mobile_scanner` (quét mã QR Tailscale thật bằng camera) trên iOS/Android.
4. **Xuất Báo cáo Tuân thủ PDF Ký số (`15`):** Sinh tệp PDF báo cáo tuân thủ Luật AI 134/2025 & BVDLCN 91/2025 kèm chuỗi băm BLAKE3.
5. **Mở rộng Enterprise (Post-24 trong `SITE.md`):** RBAC đa phòng ban, biểu đồ phân tích DuckDB/Trino, gói xuất ngoại tuyến Air-Gapped ra USB.
