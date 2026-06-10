---
phase: 1
title: Python env + ripgrep
status: completed
priority: P1
effort: 1-2h
dependencies: []
---

# Phase 1: Python env + ripgrep

## Overview
Tạo virtualenv bằng uv, cài hermes-agent editable với full `.[all]`, và cài ripgrep (đang thiếu trên máy). Đây là nền cho mọi phase sau.

## Requirements
- Functional: `.venv` tồn tại; `hermes` console script gọi được; `rg --version` chạy.
- Non-functional: uv tự quản Python (tránh alias WindowsApps); idempotent (chạy lại không lỗi).

## Architecture
- pyproject.toml khai báo console scripts (`hermes`, `hermes-acp`, ...) + extras `[all]`.
- uv tạo venv tại `.venv`, install editable `-e ".[all]"`.
- ripgrep cài qua winget (`BurntSushi.ripgrep.MSVC`) hoặc scoop fallback.

## Related Code Files
- Modify: none (chỉ tạo `.venv/`, không sửa source)
- Read: `pyproject.toml` (xác minh extras + python constraint)

## Implementation Steps
1. Đọc `pyproject.toml` xác nhận `requires-python` và danh sách extras trong `[all]`.
2. `uv python install 3.12` (an toàn vì 3.13 sát trần `<3.14`); nếu 3.13 đã OK với deps thì giữ.
3. `uv venv --python 3.12 .venv`
4. `uv pip install -e ".[all]"` — nếu 1 extra fail (vd voice deps), ghi lại extra lỗi, thử `.[all]` trừ extra đó, tiếp tục.
5. Cài ripgrep: `winget install --id BurntSushi.ripgrep.MSVC -e` (fallback scoop/choco). Verify `rg --version`.
6. Ghi nhận extras nào fail (nếu có) để phase CLAUDE.md note lại.

## Success Criteria
- [ ] `.venv` tạo xong bằng uv
- [ ] `uv pip install -e ".[all]"` hoàn tất (hoặc ghi rõ extra bị bỏ + lý do)
- [ ] `.venv\Scripts\hermes.exe --help` chạy (kiểm kỹ ở phase 2)
- [ ] `rg --version` trả về version

## Risk Assessment
- Python 3.13 sát trần `<3.14` → dùng 3.12 cho chắc.
- `.[all]` kéo dep nặng (voice/torch...) có thể fail trên Windows → cô lập extra lỗi, không chặn cả lô.
- ripgrep: winget có thể chưa cấu hình source → fallback scoop hoặc tải binary thủ công.
