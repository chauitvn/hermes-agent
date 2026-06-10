---
phase: 5
title: setup-dev.ps1
status: completed
priority: P2
effort: 1-2h
dependencies:
  - 1
  - 2
  - 3
---

# Phase 5: setup-dev.ps1

## Overview
Đóng gói các bước phase 1-3 thành 1 script PowerShell idempotent `scripts/setup-dev.ps1` để chạy lại trên máy mới.

## Requirements
- Functional: script cài uv deps + node deps + ripgrep + tạo venv + verify, chạy lại không lỗi.
- Non-functional: idempotent (skip nếu đã có); báo lỗi rõ ràng; không cần admin nếu tránh được.

## Architecture
- File `scripts/setup-dev.ps1` (kebab-case, đúng convention repo `scripts/`).
- Steps có guard `if (Test-Path ...)` / check command tồn tại trước khi cài.
- Flags: `-SkipFrontends`, `-SkipDesktop` để chạy nhanh phần Python.

## Related Code Files
- Create: `scripts/setup-dev.ps1`
- Read: `scripts/` (xem convention script hiện có)

## Implementation Steps
1. Check prerequisites: uv, node, git, claude — báo MISSING rõ ràng nếu thiếu.
2. Cài ripgrep nếu thiếu (winget → scoop fallback), guard bằng `Get-Command rg`.
3. `uv venv` nếu `.venv` chưa có; `uv pip install -e ".[all]"` (idempotent).
4. `npm install` root nếu `node_modules` chưa có (trừ khi `-SkipFrontends`).
5. Verify: `hermes --help` exit 0, `rg --version` — fail script nếu verify lỗi.
6. In summary cuối: cái gì cài, cái gì skip, extras nào bị bỏ.
7. Test idempotency: chạy script 2 lần, lần 2 phải skip sạch không lỗi.

## Success Criteria
- [ ] `scripts/setup-dev.ps1` tồn tại
- [ ] Chạy từ đầu trên state sạch → môi trường dùng được
- [ ] Chạy lần 2 (idempotent) → skip, không lỗi
- [ ] Có flags `-SkipFrontends` / `-SkipDesktop`
- [ ] Verify step fail rõ ràng khi thiếu prerequisite

## Risk Assessment
- winget/scoop có thể không có sẵn → script báo lỗi với hướng dẫn cài thủ công, không crash câm.
- ExecutionPolicy chặn script → ghi chú chạy `powershell -ExecutionPolicy Bypass -File`.
- Idempotency khó với npm/uv → dựa vào chính uv/npm tự skip, chỉ guard các bước cài tool ngoài.
