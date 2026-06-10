---
phase: 3
title: Frontends install/build
status: completed
priority: P2
effort: 2-3h
dependencies:
  - 1
---

# Phase 3: Frontends install/build

## Overview
Cài npm workspaces và verify build/dev cho TUI, Web, Desktop. Desktop (Electron 40) nặng nhất → xếp cuối, best-effort.

## Requirements
- Functional: `npm install` ở root xong; TUI build OK; Web build OK; Desktop build best-effort.
- Non-functional: không chặn nhau — TUI/Web ưu tiên, Desktop làm sau.

## Architecture
- Root `package.json` workspaces: `apps/*`, `ui-tui`, `ui-tui/packages/*`, `web`.
- TUI: esbuild/tsx. Web: Vite + React Router. Desktop: Electron 40 + Vite + Tailwind 4.
- Có script tách: `install:tui`, `install:web`, `install:desktop` trong root package.json.

## Related Code Files
- Read: root `package.json`, `ui-tui/package.json`, `web/package.json`, `apps/desktop/package.json`
- Modify: none

## Implementation Steps
1. `npm install` ở root (cài toàn bộ workspaces) — hoặc dùng `npm run install:tui` / `install:web` / `install:desktop` từng cái nếu muốn cô lập.
2. TUI: chạy script build trong `ui-tui/package.json` (esbuild) → verify output.
3. Web: `npm run build --workspace web` → verify Vite build pass.
4. Desktop (best-effort, cuối): `npm run build --workspace apps/desktop`; nếu fail (native deps Electron) → ghi lý do, không block plan.
5. Ghi lệnh dev của từng app vào CLAUDE.md (phase 4).

## Success Criteria
- [ ] `npm install` root hoàn tất
- [ ] TUI build pass
- [ ] Web build pass
- [ ] Desktop build attempt + kết quả ghi nhận (pass hoặc lý do fail)

## Risk Assessment
- Electron 40 native rebuild trên Windows có thể cần build tools (VS Build Tools/Python) → best-effort, ghi rõ.
- npm workspaces version mismatch với Node 22 → kiểm `engines` field, dùng đúng Node.
- Lần install đầu lâu/nặng → chấp nhận, chỉ chạy 1 lần.
