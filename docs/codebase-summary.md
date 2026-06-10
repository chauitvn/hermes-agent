# Hermes Agent — Codebase Summary

## Directory Structure & Module Responsibilities

### Root Level

| Path | Purpose |
|------|---------|
| `run_agent.py` | Entry point for AIAgent class; conversation loop orchestration |
| `cli.py` | HermesCLI class; interactive TUI with prompt_toolkit |
| `model_tools.py` | Tool orchestration layer; imports all tool modules to trigger registry discovery |
| `toolsets.py` | Tool groupings (web, terminal, file, browser, etc.) and platform presets |
| `hermes_state.py` | SQLite session database with WAL, FTS5 full-text search, session titles |
| `hermes_bootstrap.py` | UTF-8 stdio bootstrap for clean startup |
| `batch_runner.py` | Parallel batch processing for trajectory generation (JSONL) |
| `trajectory_compressor.py` | Compress trajectories for training data |
| `mini_swe_runner.py` | Research-focused SWE task runner |

### `agent/` — Core Agent Internals (extracted modules)

| Module | Responsibility |
|--------|-----------------|
| `conversation_loop.py` | Turn loop: model call, tool dispatch, retries, compression, post-turn hooks (~3900 LOC core) |
| `prompt_builder.py` | System prompt assembly: identity, skills, context files, memory injection |
| `context_compressor.py` | Token budget management; auto-summarization on limit overflow |
| `model_metadata.py` | Model context lengths, token estimation, routing metadata |
| `error_classifier.py` | Categorize API errors; retry vs fallback logic |
| `auxiliary_client.py` | Resolves auxiliary OpenAI clients for summarization, vision analysis |
| `display.py` | KawaiiSpinner, tool progress formatting, rich console output |
| `trajectory.py` | Save/load trajectories from disk |
| `anthropic_adapter.py` | Anthropic SDK provider adapter |
| `codex_responses_adapter.py` | Codex responses API mode |
| `bedrock_adapter.py` | AWS Bedrock adapter |
| `skill_utils.py` | Skill discovery, loading, validation |
| `skill_commands.py` | Slash command routing for skills (`/skill_name`) |
| `image_gen_registry.py` | Image generation provider registry |
| `memory_provider.py` | MemoryProvider ABC for pluggable memory backends |

### `hermes_cli/` — CLI Command Implementations

| Module | Responsibility |
|--------|-----------------|
| `main.py` | Entry point, argument parsing, command dispatch, version tracking |
| `config.py` | Config management (yaml parse, env merge), migration, schema validation |
| `setup.py` | Interactive setup wizard; provider selection, model choice, tool/skill config |
| `auth.py` | Provider resolution; OAuth flows (Nous Portal); API key validation |
| `models.py` | OpenRouter model list and filtering UI |
| `banner.py` | Welcome banner, ASCII art, version display |
| `commands.py` | CommandDef registry; slash command metadata, autocomplete, gateway helpers |
| `callbacks.py` | Interactive callbacks: clarify unknown input, sudo password, approval gates |
| `doctor.py` | Diagnostics: check deps, connectivity, config validity |
| `skills_hub.py` | Hub client; search/install/uninstall UI; slash command `/skills` |
| `skin_engine.py` | Data-driven theme engine; color, spinner, branding customization |
| `gateway.py` | Gateway process management: spawn, monitor, log streaming |
| `gateway_windows.py` | Windows-specific gateway spawn helpers (powershell, schtasks, process mgmt) |
| `env_loader.py` | .env file parsing with encoding fallbacks |
| `managed_uv.py` | uv subprocess wrapper for tool installation/updates |

### `tools/` — Tool Implementations (self-registering)

| Module | Responsibility |
|--------|-----------------|
| `registry.py` | Central tool registry: schemas, handlers, dispatch, discovery |
| `approval.py` | Dangerous command detection (rm -rf, chmod, etc.) + per-session approval |
| `terminal_tool.py` | Terminal orchestration: sudo, env lifecycle, backend selection |
| `file_operations.py` | read_file, write_file, search_files, patch, diff_file |
| `web_tools.py` | web_search, web_extract (parallel + Firecrawl backends); Gemini summarization |
| `vision_tools.py` | Image analysis via multimodal models (Anthropic, OpenAI, etc.) |
| `delegate_tool.py` | Subagent spawning; parallel task execution via RPC |
| `code_execution_tool.py` | Sandboxed Python execution; child process with API keys stripped |
| `session_search_tool.py` | Search past conversations with FTS5 + anchored context windows |
| `cronjob_tools.py` | Cron job management: create, list, delete; injection scanning |
| `skill_tools.py` | Skill search, load, view, integrate into conversation |
| `send_message_tool.py` | Send formatted messages to users (Markdown → HTML conversion) |
| `memory_tool.py` | Read/update persistent memory (MEMORY.md, USER.md) |
| `todo_tool.py` | Task list management |
| `image_generation_tool.py` | Image generation via FAL or OpenAI |
| `text_to_speech_tool.py` | TTS via edge-tts, ElevenLabs, OpenAI, MiniMax, Mistral |
| `environments/` | Terminal backend implementations |
| └─ `base.py` | BaseEnvironment ABC |
| └─ `local.py` | Local subprocess execution |
| └─ `docker.py` | Docker container execution |
| └─ `ssh.py` | SSH remote execution |
| └─ `singularity.py` | Singularity container execution |
| └─ `modal.py` | Modal serverless execution |
| └─ `daytona.py` | Daytona cloud workspace execution |

### `gateway/` — Messaging Gateway

| Module | Responsibility |
|--------|-----------------|
| `run.py` | GatewayRunner: platform lifecycle, message routing, cron orchestration |
| `config.py` | Platform configuration resolution (env vars + config.yaml) |
| `session.py` | Session store, context prompts, reset policies, routing index |
| `delivery.py` | Delivery to multiple destinations (broadcast, retry logic) |
| `status.py` | Gateway status monitoring, health checks |
| `platforms/` | Platform adapters (~20) |
| └─ `base.py` | BasePlatformAdapter ABC |
| └─ `telegram.py` | Telegram Bot API |
| └─ `discord_adapter.py` | Discord.py library |
| └─ `slack.py` | Slack Bolt SDK |
| └─ `whatsapp.py` | WhatsApp via Baileys (Node.js bridge) |
| └─ `signal.py` | Signal via signal-cli |
| └─ `matrix.py` | Matrix with end-to-end encryption |
| └─ `wecom.py` | WeCom callback-mode (defusedxml for XXE protection) |
| └─ `feishu.py` | Feishu (ByteDance) |
| └─ `email_adapter.py` | Email via SMTP |
| └─ `sms.py` | SMS via Twilio |
| └─ And others... | Viber, Messenger, Instagram, Slack Threads, Webhook, etc. |

### `cron/` — Scheduled Task Execution

| Module | Responsibility |
|--------|-----------------|
| `scheduler.py` | 60s tick loop; croniter-based job evaluation |
| `jobs.py` | Load/save jobs from ~/.hermes/cron/jobs.json; delivery via gateway |

### `acp_adapter/` — ACP Protocol Server (IDE Integration)

| Module | Responsibility |
|--------|-----------------|
| `server.py` | FastAPI ACP server for IDE clients |
| `session.py` | ACP session management |
| `auth.py` | Token-based authentication |
| `tools.py` | ACP tool definitions |
| `events.py` | Event streaming |

### `mcp_serve.py` — MCP Server

Exposes messaging tools via Model Context Protocol; used by external LLM clients calling `hermes mcp serve`.

### `tui_gateway/` — WebSocket/Stdio Transport for TUI

| Module | Responsibility |
|--------|-----------------|
| `server.py` | WebSocket server for TUI clients |
| `ws.py` | WebSocket handler, message routing |
| `transport.py` | Abstract transport (stdio, WebSocket) |

### `plugins/` — Built-in Plugins (optional, extensible)

| Path | Purpose |
|------|---------|
| `plugins/memory/` | Memory provider implementations (honcho, mem0, supermemory, etc.) |
| `plugins/discord_slash_commands/` | Discord slash command integration |
| `plugins/telecom/` | Telecommunications integrations |

### `skills/` — Bundled Skills (shipped with every install)

Organized by category:

```
skills/
├── research/          # arXiv, academic tools
├── productivity/      # OCR, documents, email
├── dev-tools/         # git, Docker, code review
├── data-analysis/     # SQL, analytics, visualization
├── creative/          # Image generation, design
├── system/            # File management, processes
├── apple/             # macOS-specific (iMessage, Reminders)
├── web/               # Web browsing, SEO
└── ...
```

Each skill is a directory with `SKILL.md` (frontmatter + instructions) + optional `scripts/` and `references/` subdirs.

### `optional-skills/` — Official Optional Skills

Same structure as `skills/` but not activated by default. User discovers via `hermes skills browse` (labeled "official") and installs with `hermes skills install`.

### `scripts/` — Installer & Utility Scripts

| Script | Purpose |
|--------|---------|
| `install.sh` | Linux/macOS installer; detects OS, installs Python 3.11, uv, Node 20, Git LFS, ripgrep, ffmpeg |
| `install.ps1` | Windows PowerShell installer; downloads uv, Python, Node, MinGit (bundled), ripgrep, ffmpeg |
| `run_tests.sh` | Hermetic test runner; per-file pytest subprocess (matches CI) |
| `run_tests_parallel.py` | Parallel test execution with per-file workers |
| `check-windows-footguns.py` | Grep-based linter for POSIX-unsafe patterns (os.kill sig=0, etc.) |
| `whatsapp-bridge/` | Node.js WhatsApp bridge (Baileys library) |

### `apps/` — Multi-Platform Frontend Workspaces (npm monorepo)

| Path | Purpose |
|------|---------|
| `apps/desktop/` | Electron app (React 19, Vite, Tailwind 4, assistant-ui); WebSocket to gateway |
| `apps/shared/` | Shared React components across desktop & web |
| `apps/bootstrap-installer/` | Windows installer bootstrap UI (React) |
| `ui-tui/` | Terminal UI (React 19 + Ink); stdio JSON-RPC to Python gateway |
| `web/` | Web dashboard (React 19 + React Router 7); WebSocket + OAuth |

### `website/` — Documentation Site

Docusaurus 3.9 site hosted at hermes-agent.nousresearch.com.

### `tests/` — Test Suite (24+ subdirectories)

Mirrors source structure:

```
tests/
├── test_agent/             # agent/ module tests
├── test_tools/             # tools/ module tests
├── test_gateway/           # gateway/ module tests
├── test_cli/               # hermes_cli/ module tests
├── test_cron/              # cron/ module tests
├── test_skills/            # skill SKILL.md parsing & integration
├── conftest.py             # pytest fixtures, markers, timeout enforcement
└── ...
```

### `docker/` — Container Configuration

| File | Purpose |
|------|---------|
| `Dockerfile` | Multi-arch (amd64, arm64) image with s6-overlay supervision |
| `docker-compose.yml` | Local dev stack |
| `docker-compose.windows.yml` | Windows-specific overrides |
| `s6-overlay/` | Supervision scripts (init, watchdog, graceful shutdown) |

### `nix/` — Nix Flake & Modules

| File | Purpose |
|------|---------|
| `flake.nix` | Main flake; outputs for x86_64-linux, aarch64-linux, aarch64-darwin |
| `nix/` | Modules for Python, Node, development shell, deployment |

### `.github/workflows/` — CI/CD Pipelines

| Workflow | Purpose |
|----------|---------|
| `tests.yml` | Run pytest on 6-slice matrix (Python 3.11–3.13, Linux/macOS/Windows); hermetic env |
| `lint.yml` | Run ruff (formatting + linting), mypy (type checking) |
| `docker-publish.yml` | Build & push multi-arch images to ghcr.io |
| `nix.yml` | Verify flake builds on Linux & macOS |
| `windows-installer.yml` | Build PowerShell installer, test on Windows runners |
| `pypi-publish.yml` | Publish to PyPI on release tag |
| `skills-index.yml` | Index bundled + optional skills for hub discovery |
| `osv-scanner.yml` | Scan for known vulnerabilities in dependencies |
| `supply-chain-audit.yml` | Flag dependency pinning changes for manual review |
| And 7 others... | Docs site, Telegram bot updates, etc. |

### Root Configuration Files

| File | Purpose |
|------|---------|
| `pyproject.toml` | Poetry-style project config; dependencies with exact pins, extras for features/platforms |
| `uv.lock` | Deterministic lock file; regenerated by `uv lock` |
| `package.json` | npm workspace root; coordinates `apps/*` and `ui-tui/` |
| `ruff.toml` | Code formatting & linting rules |
| `pytest.ini` | Pytest configuration |
| `cli-config.yaml.example` | Example user config (copied to ~/.hermes/config.yaml on first run) |
| `CONTRIBUTING.md` | Contribution guide (cross-platform, security, style, architecture) |
| `AGENTS.md` | Guide for AI coding assistants using Hermes |
| `SECURITY.md` | Security policy, vulnerability reporting |
| `LICENSE` | MIT license |

### User Home Directory (`~/.hermes/`)

| Path | Purpose |
|------|---------|
| `config.yaml` | User settings (model, terminal, toolsets, compression, etc.) |
| `.env` | API keys and secrets (not committed) |
| `auth.json` | OAuth credentials (Nous Portal) |
| `skills/` | All active skills (bundled + hub-installed + agent-created) |
| `memories/` | MEMORY.md (shared knowledge), USER.md (user profile) |
| `state.db` | SQLite session database (canonical source of truth) |
| `sessions/` | Gateway routing index (sessions.json), request dumps, transcripts (*.jsonl) |
| `cron/` | jobs.json (scheduled tasks) |
| `logs/` | Hermes logs (CLI, gateway, tools) |
| `plugins/` | User-installed plugins (memory providers, platform adapters, etc.) |
| `whatsapp/session/` | WhatsApp bridge session credentials |

---

## Key Module Interactions

### Conversation Turn Flow

```
cli.py (user input)
  ↓
run_agent.py::AIAgent._run_agent_loop()
  ├─ prompt_builder.py (assemble system prompt + skills)
  ├─ [LLM API call via OpenAI SDK]
  ├─ model_tools.py::handle_function_call()
  │   └─ tools/registry.py::dispatch() → tool handlers
  ├─ error_classifier.py (retry logic)
  ├─ context_compressor.py (on token limit)
  └─ hermes_state.py (persist session)
```

### Gateway Message Flow

```
Platform (Telegram, Discord, etc.)
  ↓
gateway/platforms/{adapter}.py (parse message)
  ↓
gateway/session.py (route to session, inject context)
  ↓
run_agent.py (same turn loop as above)
  ↓
gateway/delivery.py (format for platform, send back)
```

### Skill Loading

```
agent/skill_utils.py::discover_skills()
  ├─ skills/ (bundled)
  ├─ optional-skills/ (official, if opted in)
  ├─ ~/.hermes/skills/ (hub-installed, user-created)
  └─ ./.hermes/skills/ (project-local)

agent/prompt_builder.py::build_skills_system_prompt()
  ├─ Load each SKILL.md frontmatter
  ├─ Filter by platform (skills can declare platforms: [macos, linux])
  ├─ Filter by toolset availability (fallback_for_toolsets, requires_toolsets)
  └─ Inject skill instructions into system prompt
```

### Memory Sync

```
Turn start:
  plugins/memory/{provider}.py::prefetch()
    └─ Load session-relevant memory

Turn end:
  plugins/memory/{provider}.py::sync_turn()
    └─ Persist turn to memory backend
```

---

## Dependencies & Extra Features

**Core dependencies** (in `pyproject.toml`):
- `openai` — LLM provider abstraction
- `pydantic` — Config validation
- `pyyaml`, `ruamel.yaml` — Config files
- `prompt_toolkit` — CLI TUI
- `croniter` — Cron job scheduling
- `requests`, `httpx` — HTTP clients
- `rich` — Formatted console output
- `psutil` — Cross-platform process management
- `fastapi`, `uvicorn` — Gateway HTTP server

**Optional extras** (lazy-loaded):
- `[anthropic]` — Anthropic SDK
- `[messaging]` — Telegram, Discord, Slack, WhatsApp, etc.
- `[voice]` — STT (faster-whisper), TTS (edge-tts, ElevenLabs)
- `[browser]` — Browser automation (Playwright, Browserbase)
- `[mcp]` — MCP server support
- `[dev]` — pytest, ruff, mypy
- And 20+ others...

---

## Technology Stack Summary

| Component | Tech |
|-----------|------|
| **Core** | Python 3.11–3.13 |
| **LLM** | OpenAI-compatible APIs (chat_completions, anthropic_messages, codex_responses) |
| **Database** | SQLite (WAL, FTS5 search) |
| **CLI** | prompt_toolkit (multiline, autocomplete, theming) |
| **Web/API** | FastAPI + Uvicorn |
| **Messaging** | 20+ platform adapters (python-telegram-bot, discord.py, slack-bolt, Baileys bridge, etc.) |
| **Async** | asyncio, aiohttp |
| **Terminal** | Local (PTY), Docker, SSH, Singularity, Modal, Daytona |
| **Frontends** | React 19 + Ink (TUI), Electron 40 (Desktop), React Router 7 (Web) |
| **Container** | Docker (multi-arch), Nix flake, native Windows installer |
| **CI/CD** | GitHub Actions (16 workflows) |
| **Package mgmt** | uv (Python), npm (JavaScript), pip for distribution |

---

## Code Statistics

- **Python**: ~15,000 LOC (core) + ~25,000 LOC (skills, tests)
- **TypeScript/React**: ~10,000 LOC (TUI, Desktop, Web)
- **Tests**: 24+ test subdirectories; ~2,000 test cases
- **Skills**: 80+ across 18 bundled categories + 50+ optional
- **Platform adapters**: 20+ messaging platforms
- **Languages**: 16 (i18n across apps)

---

## Maintainability Notes

1. **Self-documenting names**: Files use kebab-case with explicit purpose (e.g., `context_compressor.py`, not `compressor.py`)
2. **Clear ABCs**: BasePlatformAdapter, BaseEnvironment, MemoryProvider guide extension
3. **Testable modules**: Each tool, adapter, environment is tested in isolation
4. **Modular architecture**: Skills, memory providers, and platform adapters are plugins — no coupling to core loop
5. **Cross-platform from day one**: POSIX abstractions prevent Windows breakage; CI tests all 3 platforms

---

## References

- **Project Overview**: See `docs/project-overview-pdr.md`
- **Code Standards**: See `docs/code-standards.md`
- **System Architecture**: See `docs/system-architecture.md`
- **Contributing**: See `CONTRIBUTING.md` in repo root
