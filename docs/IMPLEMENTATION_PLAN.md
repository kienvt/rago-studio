# Kế hoạch Triển khai Ứng dụng Desktop & Mobile — RAGO Studio (tích hợp ACP)

> **Lưu ý đồng bộ:** Toàn bộ 4 Phase (24/24 màn hình) trong kế hoạch này đã hoàn thành và được nâng cấp giao diện lên **Apple Liquid Glass (Light + Dark + `lowPowerMode`)**. Xem trạng thái mới nhất & hướng dẫn tiếp nối trên máy mới tại [HANDOFF.md](HANDOFF.md) và [WALKTHROUGH.md](WALKTHROUGH.md).

## Goal Description

Xây dựng bộ ứng dụng **RAGO Studio** (Desktop cho macOS/Windows/Linux tối ưu tới màn hình gọn `1280×853` như Surface Go 2, và Mobile Companion `390×844` cho Android/iOS) hiện thực hóa đầy đủ **24 màn hình (6 flows)** trong [SITE.md](../design/stitch/SITE.md) và design system **Civic Ledger (MobiFone × Bộ Công an)** trong [DESIGN.md](../design/stitch/DESIGN.md).

Mục tiêu cốt lõi của kế hoạch này là hợp nhất **3 năng lực nền tảng** vào một kiến trúc nhất quán trên `rago-sdk v0.4.0`:
1. **Một giao diện thống nhất cho cả Rago Native Agents lẫn External ACP Agents** (`agy acp`, `claude-agent-acp`, `pi-acp`, `codex-acp`, `gemini`...) — mọi agent đều đi qua cùng pipeline sự kiện **AG-UI 1.0 SSE**, chung khung Diff Review, Thinking/Plan, Citation Drawer và HITL Approval.
2. **Zero-Trust Security & Local Knowledge Base (NotebookLM-style):** mọi luồng chat và gọi tool từ external ACP agent đều phải đi qua hàng rào `MaskVault` (ẩn danh PII 2 chiều), tự động mount `kb-mcp` cục bộ đã che PII, và khóa cứng không cho dữ liệu mật (`SECRET` / Cấp 3+ Luật ANDL 39/2026) đi qua cloud ACP agent.
3. **Mobile Companion kết nối từ xa an toàn:** điện thoại kết nối tới Rust daemon trên Desktop/Server qua Tailscale hoặc Cloudflare Tunnel để chat tiếp với cả Rago Agent lẫn ACP Agent, đọc trích dẫn có đối chiếu `Local | Masked`, chụp/nạp tài liệu nhanh, duyệt quyền `session/request_permission` từ xa và kích hoạt **Remote Kill Switch** khi cần.

---

## Quyết định Kiến trúc đã chốt

1. **Local & Remote Rust Daemon (`apps/rago-daemon`) qua AG-UI 1.0 SSE + REST** thay cho `flutter_rust_bridge` FFI — loại bỏ độ phức tạp FFI đa nền tảng, cô lập crash giữa UI Flutter và subprocess ACP/OS Sandbox, dùng chung 100% tầng client cho Desktop & Mobile.
2. **Lớp ACP v1 Bidirectional Bridge (`apps/rago-daemon/src/acp/`)**: hỗ trợ đầy đủ `fs/read_text_file`, `fs/write_text_file`, `terminal/*`, `session/request_permission`, `SessionUpdate::Plan`, `AvailableCommandsUpdate`, ring-buffer `stderr` và dọn sạch process group (`killpg`).
3. **3 Lớp khóa Zero-Trust với Cloud ACP Agents:**
   - **Fail-Closed Air-Gap Lock:** chặn tuyệt đối cloud ACP agent khi mức phân loại `>= Level3Confidential` / `MẬT`.
   - **PII Boundary 2 chiều:** `MaskVault` + `VnPiiDetectorPlugin` che PII trước khi gửi ra ACP prompt và bắt buộc che PII đầu ra trên built-in `rago-daemon kb-mcp`.
   - **Workspace Jail & HITL Approval Hub:** mọi ghi tệp & chạy lệnh đều đi qua `WorkspaceJail`, Unified Diff preview và duyệt HITL đồng bộ Desktop + Mobile.
4. **Hệ thống giao diện nâng cấp lên Apple Liquid Glass (Light + Dark)** giữ trọn bộ sắc **Xanh MobiFone `#0060AF` • Đỏ Son `#E31837` • Vàng Sao `#F5B700`** và 6 hiệu ứng loé sáng 60fps, tự động tắt blur khi bật `lowPowerMode`.

---

## Kiến trúc Tổng thể Hệ thống

```mermaid
flowchart TB
    subgraph CLIENT["Flutter Multi-Platform App (apps/rago-app — 1 Codebase)"]
        DSK["Desktop Floating Liquid Glass Shell (1280x853)"]
        MOB["Mobile iOS 26 Liquid Glass Companion (390x844)"]
        AGUI_C["Shared AG-UI 1.0 SSE + Studio REST + Sidecar Launcher (Riverpod)"]
        DSK --> AGUI_C
        MOB --> AGUI_C
    end

    subgraph DAEMON["rago-daemon (Rust — apps/rago-daemon)"]
        API["Axum Control Plane: /v1/ag-ui + /v1/knowledge/* + /v1/studio/*"]
        RES["StudioTargetResolver (Native Rago Agent / ACP Agent)"]
        HUB["PendingApprovalHub (HITL Stream: Desktop Modal + Mobile Queue)"]
        GUARD["MaskVault (VN PII Pack + zeroize) & PolicyGate (Air-Gap)"]
        KB["Local Knowledge Engine (FTS5 + ToC + OCR Queue)"]
        KBMCP["Built-in kb-mcp Server (PiiMasker bắt buộc)"]
        AUD["Governance, BLAKE3 Audit Hash-Chain & Atomic Disk Persistence"]

        API --> RES
        API --> HUB
        API --> KB
        API --> AUD
        RES --> GUARD
        KBMCP --> KB
    end

    subgraph EXT_ACP["External ACP CLI Agents"]
        AGY["agy acp"]
        CLAUDE["claude-agent-acp"]
        PI["pi-acp / codex-acp"]
    end

    AGUI_C -- "Desktop: Loopback Sidecar / Mobile: Tailscale" --> API
    GUARD -- "JSON-RPC 2.0 over stdio" --> AGY
    GUARD -- "JSON-RPC 2.0 over stdio" --> CLAUDE
    GUARD -- "JSON-RPC 2.0 over stdio" --> PI
```

---

## Lộ trình 4 Phase (Đã hoàn thành 100%)

- [x] **Phase 1 — Core Desktop + ACP MVP:** `01`, `04`, `05`, `06`, `13`, `17`, `20`, `21` + 60fps `motion-preview` animations.
- [x] **Phase 2 — Local Knowledge (`kb-mcp`), Chunk Inspector & OCR Queue:** `09`, `10`, `11`, `12`.
- [x] **Phase 3 — Zero-Trust Governance, Vault, BLAKE3 Audit, PolicyGate & Multi-Agent:** `02`, `03`, `07`, `08`, `14`, `15`, `16`, `18`, `19` + Persistent Desktop Shell refactor.
- [x] **Phase 4 — Mobile Companion (`22`–`24`), Apple Liquid Glass (Light + Dark), Live HITL SSE, Desktop Sidecar, Atomic Disk Persistence & Multi-Platform CI/CD:** `22`, `23`, `24` + `.github/workflows/release-studio.yml`.
