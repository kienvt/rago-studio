# RAGO Studio

**RAGO Studio** là bộ sản phẩm ứng dụng, giao diện và gateway plugins được xây dựng trên nền tảng **[Rago SDK](https://github.com/kienvt/rago-sdk)** (Rust AI Agent & Multi-Agent SDK).

Dự án này được tách riêng khỏi `rago-sdk` để giữ `rago-sdk` thuần túy là một SDK lõi gọn nhẹ, trong khi **RAGO Studio** tập trung vào trải nghiệm người dùng cuối (CLI/TUI, Web/Desktop/Mobile Studio UI và các kênh chat gateway).

---

## Cấu trúc Dự án

```text
rago-studio/
├── apps/
│   ├── rago-cli/                   # Coding-Agent CLI & TUI Harness (`rago`)
│   ├── rago-daemon/                # Local & Remote Rust Daemon (AG-UI 1.0 SSE + ACP v1 Bridge + HITL Hub + MaskVault)
│   └── rago-app/                   # Flutter Desktop (1280x853) & Mobile Companion (390x844) bám sát Stitch 1:1
├── gateways/
│   ├── rago-gateway-telegram/      # Telegram Bot Gateway plugin (GatewayPlugin)
│   └── rago-gateway-zalo/          # Zalo OA Gateway plugin (GatewayPlugin)
├── design/
│   └── stitch/                     # Stitch `GovAgent-Studio-24` Design System, HTML tham chiếu & motion spec
└── docs/
    ├── CLI_GUIDE.md                # Hướng dẫn cài đặt, cấu hình và sử dụng `rago` CLI/TUI
    ├── DESKTOP_MOBILE_PLAN.md      # Kế hoạch kỹ thuật & API contract 4 Phase cho Desktop + Mobile
    ├── IMPLEMENTATION_PLAN.md      # Kế hoạch triển khai chi tiết (kiến trúc ACP + AG-UI + Zero-Trust)
    ├── WALKTHROUGH.md              # Tổng kết 24/24 màn hình, Apple Liquid Glass & kết quả kiểm định
    └── HANDOFF.md                  # Hướng dẫn bàn giao nhanh để tiếp tục code trên máy khác / AI agent mới
```

---

## 1. Rago CLI & TUI Coding-Agent (`apps/rago-cli`)

`rago` là ứng dụng Coding-Agent chạy trên terminal (`ratatui` + `crossterm`) với 8 workspace tools trong OS Sandbox, 49 slash commands, 6 mode axes, HITL approval modal kèm Unified Diff preview, Vim mode, `@file#L10-L45` mentions, `!shell` inline, `/rewind` (`Esc Esc`), và Setup/Init Wizards.

```bash
# Chạy thử ngay chế độ demo offline (không cần API key):
cargo run -p rago-cli -- --demo-headless

# Mở Provider Setup Wizard (OpenAI / Ollama / LM Studio / OpenRouter / DeepSeek / vLLM):
cargo run -p rago-cli -- setup

# Khởi tạo cấu hình dự án (AGENTS.md, .rago/config.toml):
cargo run -p rago-cli -- init

# Chạy TUI tương tác với OpenAI hoặc Ollama local:
export OPENAI_API_KEY="sk-..."
cargo run -p rago-cli -- --model gpt-4o-mini

# Hoặc cài binary `rago` vào PATH:
cargo install --path apps/rago-cli
```

Xem chi tiết tại [docs/CLI_GUIDE.md](docs/CLI_GUIDE.md).

---

## 2. Chat Gateway Plugins (`gateways/`)

Các connector bên ngoài implement `rago_gateway_sdk::GatewayPlugin` mà không chạm vào SDK Core:
- `gateways/rago-gateway-telegram`: Tích hợp Telegram Bot API (long-polling / webhook + streaming replies).
- `gateways/rago-gateway-zalo`: Tích hợp Zalo Official Account API (webhook signature verification + OA reply).

---

## 3. RAGO Studio Desktop & Mobile (`apps/rago-daemon`, `apps/rago-app`, `design/stitch/`)

Ứng dụng Desktop (macOS/Windows/Linux, tối ưu `1280×853` Surface Go 2) và Mobile Companion (`390×844` Android/iOS) bám sát 1:1 Stitch project **`GovAgent-Studio-24`**, kết hợp giữa Native Rago Agents và External ACP Agents (`agy acp`, `claude-agent-acp`, `pi-acp`) qua **AG-UI 1.0 SSE**.

```bash
# 1. Khởi chạy Local Rust Daemon (AG-UI 1.0 + ACP Bridge + HITL Hub + MaskVault):
cargo run -p rago-daemon -- --bind 127.0.0.1:8787 --no-auth

# 2. Khởi tạo platform runners & chạy Flutter Desktop/Mobile (yêu cầu Flutter SDK):
cd apps/rago-app
flutter create --platforms=macos,windows,linux,android,ios .
flutter pub get && flutter test && flutter run -d macos
```

Xem chi tiết kiến trúc và lộ trình 4 Phase tại [docs/DESKTOP_MOBILE_PLAN.md](docs/DESKTOP_MOBILE_PLAN.md).

---

## Phát triển song song với `rago-sdk` local

Mặc định `Cargo.toml` trỏ tới tag phát hành mới nhất của `rago-sdk` (`v0.4.0`). Khi cần phát triển đồng thời với thư mục `../rago-sdk` trên máy:

```bash
cp .cargo/config.toml.example .cargo/config.toml
```

Kiểm tra chất lượng toàn workspace:

```bash
cargo fmt --all --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
```

---

## Giấy phép

Apache-2.0 — xem [LICENSE](LICENSE).
