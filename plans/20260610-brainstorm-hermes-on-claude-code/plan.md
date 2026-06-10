---
title: Hermes-Agent dev environment on Claude Code (Windows)
description: ''
status: completed
priority: P2
branch: hermes-agent
tags: []
blockedBy: []
blocks: []
created: '2026-06-10T09:49:59.576Z'
createdBy: 'ck:plan'
source: skill
---

# Hermes-Agent dev environment on Claude Code (Windows)

## Overview

Setup môi trường dev cho repo hermes-agent chạy/test được trực tiếp trong Claude Code trên Windows native. Cài Python core (uv, full `.[all]`) + frontends (TUI/Desktop/Web), thêm ripgrep, viết root `CLAUDE.md` dạy session sau cách build/test/run, và `scripts/setup-dev.ps1` idempotent dùng lại được. KHÔNG đổi kiến trúc Hermes. Model khi cần chạy agent thật: OpenRouter/Ollama — KHÔNG dùng Claude subscription (rủi ro ToS).

Brainstorm nguồn: [summary.md](./summary.md)

Môi trường máy: uv ✓ · Python 3.13 ✓ · Node 22 ✓ · git ✓ · ffmpeg ✓ · claude CLI ✓ · ripgrep THIẾU · chưa có .venv.

## Phases

| Phase | Name | Status |
|-------|------|--------|
| 1 | [Python env + ripgrep](./phase-01-python-env-ripgrep.md) | Completed |
| 2 | [Verify hermes + pytest](./phase-02-verify-hermes-pytest.md) | Completed |
| 3 | [Frontends install/build](./phase-03-frontends-install-build.md) | Completed |
| 4 | [Root CLAUDE.md](./phase-04-root-claude-md.md) | Completed |
| 5 | [setup-dev.ps1](./phase-05-setup-dev-ps1.md) | Completed |

## Dependencies

<!-- Cross-plan dependencies -->
