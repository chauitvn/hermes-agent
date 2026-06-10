# CLAUDE.md — Dev quickstart (Windows / Claude Code)

Local dev/build/test workflow for working on this repo from Claude Code on **Windows native**.
For deep architecture & contribution rules see [AGENTS.md](./AGENTS.md) and [CONTRIBUTING.md](./CONTRIBUTING.md) — this file does not duplicate them.

> All commands below were verified on this machine: Python 3.12 venv (uv), Node 22, npm 11.

## Layout

Monorepo: Python core (`pyproject.toml`, requires Python `>=3.11,<3.14`) + npm workspaces (`apps/*`, `ui-tui`, `ui-tui/packages/*`, `web`).

## Setup

```powershell
# Python core — uv manages the interpreter (do NOT rely on the WindowsApps python alias)
uv venv --python 3.12 .venv
uv pip install -e ".[all]" --python .venv\Scripts\python.exe   # curated, Windows-safe extras
uv pip install -e ".[dev]" --python .venv\Scripts\python.exe   # pytest, ruff, ty — NOT in [all]

# Frontends — use `npm ci` (lockfile-faithful). `npm install` FAILS, see gotchas.
npm ci

# ripgrep (was missing) — Hermes search tools + Claude Code need it
winget install --id BurntSushi.ripgrep.MSVC -e
```

Or run the idempotent helper that does all of the above: `scripts\setup-dev.ps1`.

## Run

```powershell
.venv\Scripts\hermes.exe --help        # exit 0; lists subcommands
.venv\Scripts\hermes.exe doctor         # diagnose (model-not-configured warnings are normal)
.venv\Scripts\hermes.exe model          # pick provider/model
.venv\Scripts\hermes.exe chat           # interactive agent
```

## Test

```powershell
$env:PYTHONUTF8 = 1
# Mirror CI: exclude integration tests. Ignore one upstream test broken on Windows (see gotchas).
.venv\Scripts\python.exe -m pytest -m "not integration" --timeout=30 `
  --ignore=tests/tools/test_search_hidden_dirs.py
# Or the parallel runner (one pytest subprocess per file):
.venv\Scripts\python.exe scripts\run_tests_parallel.py
```

Verified: 30284 tests collect; sample slices pass (e.g. `tests/agent/test_error_classifier.py` 258 passed).

## Frontends

```powershell
npm run build --workspace ui-tui        # → ui-tui/dist/entry.js
npm run build --workspace web           # → hermes_cli/web_dist/
npm run build --workspace apps/desktop  # Electron build (heavy; verified OK)

npm run dev --workspace web             # Vite dev server
npm run dev --workspace ui-tui          # TUI watch
npm run dev --workspace apps/desktop    # Electron + renderer (concurrently)
```

## Windows gotchas

- **Use `uv`-managed Python**, not the WindowsApps `python.exe` alias (it's a Store stub).
- **`.venv\Scripts\`**, not `bin/` (POSIX). Console scripts are `.exe` (`hermes.exe`, `hermes-acp.exe`).
- **Frontends: `npm ci`, not `npm install`.** `npm install` hits an esbuild hoisting bug on Windows (`Expected "0.28.0" but got "0.27.7"` in `tsx/node_modules/esbuild`). `npm ci` installs exactly from `package-lock.json` and works. CI uses `npm ci` too.
- **`pytest` lives in `.[dev]`**, not `.[all]`. Install both.
- **`tests/tools/test_search_hidden_dirs.py`** has an upstream bug on Windows: a `skipif` calls `subprocess.run(["which", "rg"])` at collection time; `which` doesn't exist on Windows → `FileNotFoundError [WinError 2]` aborts the whole collection. `--ignore` that file (don't "fix" it — it's upstream). All other tests collect fine.
- **Set `PYTHONUTF8=1`** for pytest to avoid encoding issues (core already forces UTF-8 stdio via `hermes_bootstrap.py`).
- ripgrep installs to user PATH via winget — **open a new shell** after install for `rg` to resolve.
- **Keep `.ps1` files pure ASCII.** Windows PowerShell 5.1 reads UTF-8-without-BOM scripts wrong; a stray non-ASCII char (em-dash `—`, smart quotes) corrupts the token stream from that point on, producing baffling errors like `The term 'else' is not recognized`. Use plain `-` and `'`/`"` in scripts.

## Model for testing

When you need a real model to exercise the agent loop, use **OpenRouter** (has free-tier models) or a local **Ollama/LM Studio** endpoint — configure with `hermes model`.

**Do NOT** wire a Claude Pro/Max subscription OAuth token into Hermes as a provider: it violates Anthropic's ToS (that token is licensed only for Claude Code / the Claude app) and risks account suspension. To use Claude legitimately here, either set `ANTHROPIC_API_KEY` (pay-per-token, provider `anthropic`) or delegate coding to the Claude Code CLI via the bundled `claude-code` skill (`claude -p ...`).
