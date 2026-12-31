# RAGO Studio — Kế hoạch Kiến trúc & Triển khai Ứng dụng Desktop và Mobile (tích hợp ACP)

> **Nguồn thiết kế UI chuẩn (Source of Truth):** Stitch Project **`GovAgent-Studio-24`** (`projects/14782853354913484199`), Design System [STITCH_DESIGN_SYSTEM.md](../design/stitch/STITCH_DESIGN_SYSTEM.md), đặc tả [SITE.md](../design/stitch/SITE.md), [DESIGN.md](../design/stitch/DESIGN.md) và HTML tham chiếu tại `design/stitch/screens/`.
> **Nền tảng SDK:** `rago-sdk` (`v0.4.0` — `rago`, `rago-agui`, `rago-acp`, `rago-mcp`, `rago-knowledge`, `rago-guardian`, `rago-security`, `rago-server`).

---

## 1. Kiến trúc Tổng thể: 1 Flutter Codebase ↔ `rago-daemon` (AG-UI 1.0 + ACP + MCP)

Thay vì duy trì 2 tầng giao tiếp tách biệt (FFI cho Desktop, HTTP cho Mobile), RAGO Studio sử dụng kiến trúc **Local/Remote Rust Daemon (`apps/rago-daemon`) + Flutter Multi-Platform App (`apps/rago-app`)**:

- **Desktop (macOS / Windows / Linux — tối ưu `1280×853` Surface Go 2):** Flutter spawn và giám sát `rago-daemon --local` trên loopback `127.0.0.1:<port>` kèm bearer token sinh ngẫu nhiên mỗi phiên.
- **Mobile Companion (Android / iOS — `390×844`):** Dùng cùng codebase Flutter (Adaptive Shell 3 tab), kết nối `rago-daemon --server` trên Desktop/Server qua Tailscale hoặc Cloudflare Tunnel bằng Device Pairing Token.
- **Hợp nhất Native Agent & External ACP Agent:** Mọi agent bên ngoài (`agy acp`, `claude-agent-acp`, `pi-acp`, `codex-acp`, `gemini`...) đều được `AcpMemberAdapter` bọc dưới cùng giao diện thực thi và phát sự kiện theo chuẩn **AG-UI 1.0 SSE** (`REASONING_*`, `TEXT_MESSAGE_*`, `TOOL_CALL_*`, `CUSTOM`).

```mermaid
flowchart TB
    subgraph APP["apps/rago-app (Flutter — 1 Codebase)"]
        D["Desktop Adaptive Shell (1280x853)"]
        M["Mobile Companion Shell (390x844)"]
        C["AG-UI 1.0 SSE Client + Studio REST Client + Riverpod"]
        D --> C
        M --> C
    end

    subgraph DAEMON["apps/rago-daemon (Rust Control Plane)"]
        AX["Axum API: /v1/ag-ui + /v1/studio/* + /v1/knowledge/*"]
        HUB["PendingApprovalHub (HITL Stream: Desktop Modal + Mobile Queue)"]
        SEC["MaskVault (VN PII Pack) + PolicyGate (Air-Gap / HWM)"]
        NAT["Native Rago Agent / Team / On-Prem LLM"]
        ACP["AcpProcessManager + AcpBridge (fs/*, terminal/*, Plan, stderr, killpg)"]
        KB["Local Knowledge Engine (SqliteHybridStore + TocExtractor + Graph + kb-mcp)"]
        AX --> SEC
        AX --> HUB
        AX --> KB
        SEC --> NAT
        SEC --> ACP
        ACP -. "session/request_permission + fs/write + terminal" .-> HUB
        ACP -. "session/new mcp_servers (PII Masked)" .-> KB
    end

    C -- "AG-UI 1.0 SSE + REST" --> AX
    ACP -- "JSON-RPC 2.0 over stdio" --> EXT["agy acp / claude-agent-acp / pi-acp / custom"]
```

---

## 2. Bất biến Bảo mật cho External ACP Agents

1. **Fail-Closed Air-Gap Lock:** Khi Workspace/Notebook có mức độ mật `MẬT` (`SECRET` / `Level4Secret` / `Level5TopSecret`) hoặc `HẠN CHẾ` cấu hình khóa nội bộ (`Level3Confidential`), PolicyGate **chặn tuyệt đối** các cloud ACP agent chưa được xác nhận `on_prem_verified`, tự chuyển luồng sang `On-Prem LLM`.
2. **PII Boundary 2 chiều (`MaskVault`):** Mọi prompt gửi sang `session/prompt` của external ACP agent được quét và thay thế bằng token (`<PERSON_1>`, `<CCCD_1>`, `<PHONE_1>`, `<MST_1>`); kết quả trả về được unmask có chọn lọc ở phía local và đánh dấu bằng pill inline.
3. **Built-in `kb-mcp` Masked Injection:** Khi `session/new` được gọi cho ACP agent, daemon tự động truyền `kb-mcp` có bật `PiiMasker` để agent ngoài truy vấn tri thức cục bộ mà không bao giờ nhận PII thô.
4. **Workspace Jail & Unified Diff trước khi ghi đĩa:** Mọi RPC chiều ngược `fs/read_text_file`, `fs/write_text_file` và `terminal/create` từ ACP agent đều đi qua `WorkspaceJail`, sinh Unified Diff preview (`06-diff-file-review`), và yêu cầu phê duyệt HITL qua `PendingApprovalHub` (`13-hitl-permission-modal` / `21-mobile-approvals-queue`).

---

## 3. Đồng bộ Design System từ Stitch (`GovAgent-Studio-24`)

Mọi màn hình Flutter bám sát 1:1 [STITCH_DESIGN_SYSTEM.md](../design/stitch/STITCH_DESIGN_SYSTEM.md) và HTML gốc tại `design/stitch/screens/`:

| Token | Giá trị chuẩn (Civic Ledger — MobiFone × Bộ Công an) | Ghi chú |
| --- | --- | --- |
| `bgCanvas` | `#F7F8FA` / `#F8F9FB` | Nền workspace phẳng, không đổ bóng nặng |
| `bgSurface` | `#FFFFFF` | Card, TopBar (`44px`), LeftRail (`240px`), RightDrawer (`320px`) |
| `bgSubtle` | `#F2F4F6` / `#EEF1F5` | Chip, hover, inactive tab |
| `borderDefault` | `#DFE3EA` / `#C4C5D7` | Viền hairline `1px` sắc nét |
| `primary` | `#0060AF` (Xanh MobiFone) | Thống nhất thay cho `#1D4ED8` cũ; hỗ trợ `#004886` hover |
| `secondaryRed` | `#E31837` (Đỏ Son) | Điểm nhấn thương hiệu & cảnh báo nguy cấp |
| `tertiaryGold` | `#F5B700` (Vàng Sao) | Điểm nhấn Khiên–Sao & trạng thái chờ duyệt |
| `piiViolet` | `#712AE2` trên nền `#EADDFF` viền `#D2BBFF` | Pill token ẩn danh `<PERSON_1>`, `<CCCD_1>` |
| Typography | `Inter` (UI/body tiếng Việt) + `JetBrains Mono` (code/diff/tool/badges) | Bám scale `28/22/18/16/14/13/12/11px` |
| Classification | `CÔNG KHAI` (`#059669`), `NỘI BỘ` (`#0060AF`), `HẠN CHẾ` (`#D97706`), `MẬT` (`#DC2626`) | Ánh xạ 1-1 với `rago_core::DataClassification` (1..5) |
| Low-Power Guard | Cờ `reduceMotion` / `lowPowerMode` | Tự tắt blur/glow xoay trên CPU 2-core (Surface Go 2) |

---

## 4. Hợp đồng API của `apps/rago-daemon`

- **Health & Discovery:** `GET /healthz`, `GET /v1/studio/bootstrap`
- **AG-UI 1.0 Streaming:** `POST /v1/ag-ui` (hỗ trợ cả `agentId = "rago:*"` lẫn `agentId = "acp:*"` kèm `forwardedProps.classification`, `forwardedProps.mode`, `forwardedProps.cwd`)
- **ACP Agents Manager (`01`, `17`):**
  - `GET /v1/studio/acp-agents` (danh sách cấu hình + trạng thái)
  - `POST /v1/studio/acp-agents/scan` (auto-scan `$PATH`: `agy`, `claude`, `claude-agent-acp`, `pi`, `pi-acp`, `codex-acp`, `gemini`)
  - `POST /v1/studio/acp-agents` / `DELETE /v1/studio/acp-agents/{id}`
  - `POST /v1/studio/acp-agents/{id}/test` (chạy `initialize` handshake thật, trả về `agentInfo`, `capabilities`, `latencyMs`, `stderrTail`)
- **HITL & Diff Review (`06`, `13`, `21`):**
  - `GET /v1/studio/approvals` (danh sách chờ duyệt)
  - `GET /v1/studio/approvals/stream` (SSE đẩy tức thời tới Desktop Modal & Mobile Approvals Queue)
  - `POST /v1/studio/approvals/{id}/decide` (`allow_once` | `allow_session` | `deny` + optional feedback)
- **Sessions & PII Vault (`04`, `05`, `14`, `20`):**
  - `GET /v1/studio/sessions`, `POST /v1/studio/sessions`
  - `GET /v1/studio/sessions/{id}/pii-vault`, `POST /v1/studio/sessions/{id}/pii-vault/purge`
- **Local Knowledge & Pairing (`09`–`12`, `19`, `22`–`24`):**
  - `GET/POST /v1/studio/notebooks`, `POST /v1/knowledge/search`, `POST /v1/studio/kill-switch`

---

## 5. Lộ trình 4 Phase & Trạng thái Thực thi

| Phase | Phạm vi Màn hình (`SITE.md`) | Thành phần Rust & Flutter |
| --- | --- | --- |
| **Phase 1 (Đang triển khai)** | `01`, `04`, `05`, `06`, `13`, `17` + Mobile preview `20`, `21` | `apps/rago-daemon` (ACP v1 bridge + `AcpProcessManager` + `PendingApprovalHub` + `MaskVault` + Air-Gap lock + AG-UI SSE) & `apps/rago-app` (Civic Ledger theme từ Stitch + Desktop/Mobile shells + 8 màn hình Phase 1) |
| **Phase 2** | `09`, `10`, `11`, `12` | `SqliteHybridStore` + `TocExtractor` + `kb-mcp` auto-inject + OCR Ingestion Queue SSE |
| **Phase 3** | `02`, `03`, `07`, `08`, `14`, `15`, `16`, `18`, `19` | SQLCipher/Vault, Multi-Agent Split Comparison, PolicyGate TOML live editor, Audit export ký số, MCP Registry |
| **Phase 4** | `20`–`24` full + Dark Mode + Packaging | Tailscale/Tunnel QR Pairing, Biometric lock, Remote Kill Switch, MSIX/DMG/AppImage/APK/IPA |
