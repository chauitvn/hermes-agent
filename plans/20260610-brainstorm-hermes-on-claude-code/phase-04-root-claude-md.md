---
phase: 4
title: Root CLAUDE.md
status: completed
priority: P2
effort: 1h
dependencies:
  - 2
  - 3
---

# Phase 4: Root CLAUDE.md

## Overview
Viết `CLAUDE.md` ở project root dạy mọi session Claude Code sau cách build/test/run repo này, kèm cạm bẫy Windows + lệnh đã verify ở phase 1-3.

## Requirements
- Functional: file `C:\Source_Code\hermes-agent\CLAUDE.md` chứa lệnh build/test/run từng phần, quy ước, cạm bẫy.
- Non-functional: ngắn gọn, chỉ chứa thông tin đã verify thực tế (không bịa).

## Architecture
- File static markdown ở root; Claude Code tự load làm project instructions.
- Phân biệt với AGENTS.md (đã có, của upstream) — CLAUDE.md là layer dev-local.

## Related Code Files
- Create: `CLAUDE.md` (root)
- Read: `AGENTS.md`, `CONTRIBUTING.md` (tránh trùng lặp, link sang)

## Implementation Steps
1. Đọc `AGENTS.md` + `CONTRIBUTING.md` để không lặp lại; link sang thay vì copy.
2. Mục **Setup**: lệnh uv venv + `.[all]` (đã verify phase 1), cài ripgrep.
3. Mục **Run**: `.venv\Scripts\hermes.exe ...` các subcommand chính.
4. Mục **Test**: lệnh pytest (`-m "not integration"`), `scripts/run_tests_parallel.py`.
5. Mục **Frontends**: lệnh install/build/dev TUI/Web/Desktop (từ phase 3).
6. Mục **Windows gotchas**: Python qua uv (không dùng alias WindowsApps), UTF-8 stdio (`hermes_bootstrap.py`), `.venv\Scripts\` thay vì `bin/`, extras bị bỏ (nếu có).
7. Mục **Model for testing**: OpenRouter/Ollama; ghi rõ KHÔNG dùng Claude subscription token.

## Success Criteria
- [ ] `CLAUDE.md` tồn tại ở root
- [ ] Mọi lệnh trong file là lệnh đã chạy thật ở phase 1-3
- [ ] Có mục Windows gotchas + model-for-testing
- [ ] Link sang AGENTS.md/CONTRIBUTING.md, không lặp nội dung

## Risk Assessment
- Trùng lặp với AGENTS.md → link, đừng copy.
- File phình to → giữ ngắn, chỉ dev workflow; chi tiết để docs/.
