---
phase: 2
title: Verify hermes + pytest
status: completed
priority: P1
effort: 1h
dependencies:
  - 1
---

# Phase 2: Verify hermes + pytest

## Overview
Xác minh môi trường Python hoạt động: `hermes --help` exit 0 và pytest collect+chạy được (loại integration tests gọi API thật).

## Requirements
- Functional: `hermes --help` exit 0; `hermes doctor` chạy; `pytest -m "not integration"` collect được.
- Non-functional: không cần API key/model để chạy unit tests.

## Architecture
- Test runner: `scripts/run_tests_parallel.py` (per-file pytest subprocess) hoặc `pytest` trực tiếp.
- CI dùng `pytest -m "not integration" --timeout=30` → mirror local.

## Related Code Files
- Read: `scripts/run_tests_parallel.py`, `pyproject.toml` (pytest config/markers)
- Modify: none

## Implementation Steps
1. `.venv\Scripts\hermes.exe --help` → kỳ vọng exit 0, liệt kê subcommands.
2. `.venv\Scripts\hermes.exe doctor` → ghi nhận cảnh báo (model chưa cấu hình là bình thường).
3. `.venv\Scripts\python.exe -m pytest --collect-only -m "not integration" -q` → xác nhận collect được, không import error.
4. Chạy 1 slice nhỏ: `pytest tests/agent -m "not integration" --timeout=30 -q` để kiểm thực tế.
5. Ghi pass/fail rate; nếu có import lỗi do extra thiếu (từ phase 1) → note vào CLAUDE.md, không cố fix tất cả.

## Success Criteria
- [ ] `hermes --help` exit 0
- [ ] `pytest --collect-only -m "not integration"` không import error
- [ ] Ít nhất 1 thư mục test chạy được, ghi nhận kết quả
- [ ] Cạm bẫy Windows (UTF-8 stdio, path) ghi lại nếu gặp

## Risk Assessment
- Import error do extra bị bỏ ở phase 1 → cô lập, note lại, không block.
- Một số test yêu cầu nhị phân ngoài (ffmpeg đã có) → bỏ qua test thiếu dep.
- pytest trên Windows: path dài/encoding → set `PYTHONUTF8=1` nếu cần.
