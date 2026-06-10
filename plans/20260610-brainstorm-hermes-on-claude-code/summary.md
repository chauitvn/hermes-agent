# Brainstorm Summary — Custom Hermes-Agent để dev/run trên Claude Code

**Date:** 2026-06-10
**Status:** Approved (Hướng A, full `.[all]`)
**Topic:** Setup repo hermes-agent chạy/dev được trực tiếp trong session Claude Code (Windows native)

---

## Problem statement

User muốn "custom project chạy trực tiếp trên Claude Code". Sau làm rõ: mục tiêu là **dev/run/test repo hermes-agent từ trong Claude Code** trên Windows native — KHÔNG đổi kiến trúc Hermes.

## Requirements (đã chốt)

- **Expected output:** (1) `.venv` cài xong, `hermes --help` + `pytest` chạy được; (2) `CLAUDE.md` ở project root dạy session sau cách build/test/run; (3) `scripts/setup-dev.ps1` idempotent dùng lại được.
- **Acceptance:** `hermes --help` exit 0; `pytest -m "not integration"` collect+run được; setup script chạy sạch trên máy mới.
- **Scope:** Python core + TUI + Desktop + Web (cả 4). Extras: **full `.[all]`**.
- **Out of scope:** provider Claude-subscription (rủi ro ToS — loại), config MCP/ACP (làm sau nếu cần), đóng gói release.
- **Constraints:** Windows native, Python 3.11–<3.14 (máy có 3.13), uv-managed; không sửa core architecture.
- **Touchpoints:** `pyproject.toml`, `package.json` (workspaces), `scripts/`, root `CLAUDE.md` (mới), `.venv` (mới).

## Môi trường hiện tại

uv ✓ · Python 3.13 ✓ · Node 22 ✓ · git ✓ · ffmpeg ✓ · claude CLI ✓ · **ripgrep THIẾU** · **chưa có .venv** · Python trỏ WindowsApps alias (nên để uv tự quản Python).

## Approaches đã cân nhắc

| # | Hướng | Verdict |
|---|-------|---------|
| **A** | Dev env + CLAUDE.md + setup script; model test = OpenRouter/Ollama | ✅ **Chọn** — khớp deliverable, KISS, hợp lệ |
| B | Provider plugin dùng OAuth token Claude subscription | 🚫 Loại — vi phạm ToS Anthropic, mong manh kỹ thuật |
| C | Hermes ↔ Claude Code qua `hermes mcp serve` + skill `claude-code` | ➕ Bổ trợ, làm sau nếu cần |

## Giải pháp chốt (Hướng A)

1. **Python core:** uv tạo venv (ưu tiên 3.12 nếu 3.13 vướng dep), `uv pip install -e ".[all]"`. Cài **ripgrep**.
2. **Frontends:** `npm install` (root workspaces) cho TUI/Desktop/Web; ghi rõ lệnh dev/build từng cái. Desktop (Electron 40) để cuối — nặng, không chặn phần khác.
3. **CLAUDE.md (root):** lệnh build/test/run từng phần, quy ước, cạm bẫy Windows (UTF-8 stdio qua `hermes_bootstrap.py`, đường dẫn, Python version).
4. **scripts/setup-dev.ps1:** idempotent — cài uv/node deps + ripgrep + tạo venv + verify.
5. **Model khi cần chạy agent thật:** OpenRouter (free tier) hoặc Ollama local. KHÔNG dùng Claude subscription.

## Rủi ro & mitigation

- Python 3.13 sát trần `<3.14` → fallback `uv python install 3.12`.
- `.[all]` nặng (voice deps...) → nếu fail từng phần, cô lập extra lỗi, tiếp tục phần còn lại.
- Build Desktop nặng/lâu → xếp cuối pipeline.
- ripgrep thiếu → cài qua winget/scoop trong setup script.

## Success metrics

- `hermes --help` → exit 0
- `pytest -m "not integration" --timeout=30` → collect & chạy (pass rate ghi nhận)
- TUI/Web build OK; Desktop build best-effort
- Session Claude Code mới đọc CLAUDE.md là biết cách thao tác repo

## Next steps

→ `/ck:plan` tạo phase-by-phase: (1) Python env + ripgrep, (2) verify hermes+pytest, (3) frontends install/build, (4) CLAUDE.md, (5) setup-dev.ps1.

## Unresolved questions

- Chọn model nguồn cụ thể nào cho test thật (OpenRouter vs Ollama) — quyết khi tới bước cần chạy agent, không chặn setup.
