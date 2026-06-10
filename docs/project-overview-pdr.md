# Hermes Agent — Product Overview & Development Requirements

## Project Overview

**Hermes Agent** is a self-improving AI agent built by Nous Research. It's the only agent with a built-in learning loop — it creates skills from experience, improves them during use, nudges itself to persist knowledge, searches its own past conversations, and builds a deepening model of who you are across sessions.

- **License**: MIT
- **Version**: 0.16.0
- **Python**: 3.11–3.13 (uv-managed)
- **Node.js**: 20+ (optional — required for browser tools, WhatsApp bridge)
- **Deployment**: $5 VPS, GPU clusters, serverless (Modal, Daytona, Docker, Nix, native Windows)

### Core Value Propositions

1. **Built-in Learning Loop**: Skills are created autonomously from experience; they self-improve during use; FTS5 session search with LLM summarization enables cross-session recall; Honcho dialectic user modeling
2. **Provider Agnostic**: Works with any OpenAI-compatible API — Nous Portal, OpenRouter (200+ models), NVIDIA NIM, Anthropic, local vLLM/Ollama, etc. Switch with `hermes model` — no lock-in
3. **Multi-Platform Messaging**: Telegram, Discord, Slack, WhatsApp, Signal, Matrix, WeChat, Feishu, Email, SMS — all from a single gateway process
4. **Real Terminal Interface**: Multiline editing, slash-command autocomplete, streaming tool output, interrupt-and-redirect in a full TUI
5. **Scheduled Automation**: Built-in cron scheduler with natural-language job creation; delivery to any platform
6. **Delegation & Parallelization**: Spawn isolated subagents for parallel workstreams; Python RPC layer collapses multi-step pipelines
7. **Research-Ready**: Batch trajectory generation, trajectory compression for training next-gen tool-calling models

---

## Product Development Requirements

### Functional Requirements

#### F1: Agent Core Loop
- **Requirement**: Conduct multi-turn conversations with LLM providers using OpenAI-compatible APIs
- **Implementation**: `run_agent.py::AIAgent._run_agent_loop()` — build system prompt, call LLM, dispatch tools, retry on failure, compress on token budget overflow
- **Acceptance**: Tool calls execute, results stream back, session persists to SQLite, context limits respected

#### F2: Tool Orchestration
- **Requirement**: Self-registering tool system with schema publication and dispatch
- **Implementation**: `tools/registry.py` — central registry; each tool calls `registry.register()` at import; `model_tools.py` triggers discovery; tools grouped into toolsets (`web`, `terminal`, `file`, `browser`, etc.)
- **Acceptance**: New tools auto-discover; toolsets enable/disable per platform; tool calls execute with correct args

#### F3: Skill System
- **Requirement**: Composable, versioned instruction sets with setup-on-load metadata and platform gating
- **Implementation**: `skills/` (bundled), `optional-skills/` (official, disabled by default), user/project plugins (~/.hermes/plugins/, ./.hermes/plugins/)
- **Acceptance**: Skills load from multiple sources; SKILL.md frontmatter controls visibility; missing env vars trigger secure setup; platform gating filters incompatible skills

#### F4: Session Persistence
- **Requirement**: Store conversations, enable FTS5 search, support per-session context/reset policies
- **Implementation**: `hermes_state.py` — SQLite with WAL, FTS5 full-text search, session titles, gateway routing index in `~/.hermes/sessions/sessions.json`
- **Acceptance**: Sessions survive agent restart; search finds past turns; session reset clears context per policy

#### F5: Gateway & Messaging
- **Requirement**: Route messages from 20+ platforms to agent; handle multi-user sessions; deliver responses back to platform
- **Implementation**: `gateway/run.py`, `gateway/platforms/` adapters (Telegram, Discord, Slack, WhatsApp, Signal, Matrix, WeChat, Feishu, Email, SMS); `gateway/session.py` routes incoming msg to session, queues response
- **Acceptance**: Message from platform arrives at agent; response delivers back; multi-user isolation works; platform-specific formatting respected

#### F6: Scheduled Jobs
- **Requirement**: Create, store, execute cron jobs with natural-language descriptions; deliver results to platforms
- **Implementation**: `cron/scheduler.py` (60s tick, croniter-based), `cron/jobs.py` (~/.hermes/cron/jobs.json), dispatch to any platform via gateway
- **Acceptance**: Jobs execute on schedule; missed jobs catch up on restart; delivery respects platform availability

#### F7: Memory & Learning
- **Requirement**: Persist knowledge across sessions (MEMORY.md, USER.md); nudge agent to update; support pluggable memory providers
- **Implementation**: `plugins/memory/` providers (honcho, mem0, supermemory, byterover, hindsight, holographic, openviking, retaindb); sync on turn end; prefetch on turn start
- **Acceptance**: Memory updates survive agent restart; new providers implement MemoryProvider ABC; config-time provider selection works

#### F8: Code Execution
- **Requirement**: Execute Python scripts in sandboxed subprocess with RPC access to tools
- **Implementation**: `tools/code_execution_tool.py` — child process with env vars stripped, RPC bridge to parent tools
- **Acceptance**: Script runs, tool calls via RPC work, API keys not exposed in child env, output captured

#### F9: Terminal Backends
- **Requirement**: Support local, Docker, SSH, Singularity, Modal, Daytona environments
- **Implementation**: `tools/environments/` — BaseEnvironment ABC; each backend (local.py, docker.py, ssh.py, etc.) implements Popen-like interface
- **Acceptance**: Terminal commands route to correct backend; output streams back; long-running procs interrupt cleanly

#### F10: Configuration & Setup
- **Requirement**: First-run setup wizard; provider selection (Nous Portal OAuth, OpenRouter, custom); model switching; tool/skill selection
- **Implementation**: `hermes_cli/setup.py` (interactive wizard), `hermes_cli/config.py` (YAML + env vars), `hermes_cli/auth.py` (OAuth, Nous Portal), `~/.hermes/` user dir
- **Acceptance**: Setup completes without manual config edits; `hermes model` switches providers cleanly; creds stored securely in `.env`

#### F11: CLI & TUI
- **Requirement**: Interactive terminal interface with slash commands, multiline editing, autocomplete, streaming output
- **Implementation**: `cli.py::HermesCLI` — prompt_toolkit integration, `hermes_cli/commands.py` (CommandDef registry), slash-command dispatch, skin engine for theming
- **Acceptance**: Multiline editing works, slash commands autocomplete, streaming output displays, Ctrl+C interrupts cleanly

#### F12: Frontends
- **Requirement**: TUI (React 19 + Ink), Desktop (Electron + React 19), Web Dashboard (React 19 + React Router 7)
- **Implementation**: `ui-tui/` (stdio JSON-RPC to Python gateway), `apps/desktop/` (WebSocket + IPC preload), `web/` (WebSocket + OAuth)
- **Acceptance**: TUI spawns gateway child, communicates via JSON-RPC; Desktop uses IPC tickets; Web Auth flows work

#### F13: Skill Hub
- **Requirement**: Discover, install, manage skills from a central registry
- **Implementation**: `hermes_cli/skills_hub.py` — hub API calls, `/skills` slash command, install to ~/.hermes/skills/
- **Acceptance**: Browse hub, install skill, skill loads in next session, uninstall removes it

#### F14: Context Compression
- **Requirement**: Summarize old turns when approaching context limit
- **Implementation**: `agent/context_compressor.py` — keep recent turns, summarize old ones using auxiliary client, inject compressed summary in next request
- **Acceptance**: Token budget respected, session quality degrades gracefully, compression threshold configurable

### Non-Functional Requirements

#### N1: Cross-Platform Support
- **Requirement**: Run on Linux, macOS, Windows (native + WSL2), Termux, and CI environments without modification
- **Implementation**: POSIX abstractions (psutil for process mgmt, pathlib for paths, platform checks for syscalls), Windows-native installers (install.ps1), CI in .github/workflows/
- **Acceptance**: All platforms tested in CI; no hardcoded /tmp, /bin, or lsof-style calls; install.sh && install.ps1 stay synchronized

#### N2: Security
- **Requirement**: Prevent shell injection, prompt injection, symlink bypass, secret leakage; gate dangerous commands
- **Implementation**: `shlex.quote()` for shell interpolation, `os.path.realpath()` for symlink resolution, `tools/approval.py` (dangerous command regex + user approval), env var stripping in code_execution_tool, write deny list
- **Acceptance**: No shell injection found in code review, dangerous commands require approval, API keys never logged, symlink attacks blocked

#### N3: Performance
- **Requirement**: Handle long conversations, parallel tool execution, 20+ platform adapters without thread starvation or deadlock
- **Implementation**: Async/await (FastAPI, gateway), thread pools (Executor) for blocking I/O, streaming responses, context compression to cap token growth
- **Acceptance**: 100+ turn sessions load in <2s, 10 concurrent platform messages handle cleanly, no thread exhaustion under load

#### N4: Reliability
- **Requirement**: Retry transient failures; gracefully degrade when services unavailable; restart cleanly
- **Implementation**: `tenacity` for retries with exponential backoff, error_classifier.py for categorization, provider fallback, gateway restart detection
- **Acceptance**: Transient API errors retry 3x before failing; unavailable toolsets degrade gracefully; agent restarts without losing session state

#### N5: Observability
- **Requirement**: Log all significant events; expose metrics; support tail -f of live sessions
- **Implementation**: Python logging with structured fields, `hermes_cli/main.py` log configuration, `~/.hermes/logs/` directory, optional observability extras (OpenTelemetry, etc.)
- **Acceptance**: Errors have stack traces, tool execution logged, gateway startup logged, live-tail works

#### N6: Maintainability
- **Requirement**: Modular, testable code; clear separation of concerns; no files >200 LOC without good reason
- **Implementation**: kebab-case filenames with descriptive purpose, ABC for extensibility (BaseEnvironment, BasePlatformAdapter, MemoryProvider), tests in `tests/` matching source structure
- **Acceptance**: New contributor onboards in <1hr; test coverage >75%; architecture decisions documented in CONTRIBUTING.md

#### N7: Supply Chain Security
- **Requirement**: Pin all dependencies to exact versions with `<next_major` upper bounds; audit transitive deps for known vulns
- **Implementation**: `pyproject.toml` with `==X.Y.Z` pins or `>=X,<next_major` for transitives, `uv lock` for deterministic resolution, `.github/workflows/supply-chain-audit.yml` + `.github/workflows/osv-scanner.yml`
- **Acceptance**: No unbounded ranges in pyproject; supply-chain CI blocks PRs that loosen pins; uv.lock stays synchronized

---

## Roadmap & Milestones

### Phase 1: Foundation (v0.13–0.15) — COMPLETE
- Core agent loop with multi-provider support
- Basic tool system (terminal, file, web)
- SQLite session store with FTS5
- CLI with prompt_toolkit TUI
- Gateway with Telegram, Discord, Slack

### Phase 2: Extensibility (v0.16–0.18) — IN PROGRESS
- Skill system with bundled + optional + hub-installed skills
- Memory providers (Honcho, Mem0, etc.)
- 15+ additional platform adapters
- Context compression
- TUI (React + Ink), Desktop (Electron), Web Dashboard

### Phase 3: Intelligence & Automation (v0.19–0.21) — PLANNED
- Autonomous skill creation from experience
- Self-improving skills
- Advanced user modeling
- Batch trajectory generation & compression
- Improved search & summarization

### Phase 4: Scale & Production (v0.22+) — PLANNED
- High-throughput gateway (100+ concurrent users)
- Advanced observability (OpenTelemetry, APM)
- Multi-tenant support
- Performance tuning for large organizations
- Enterprise licensing & SSO

---

## Success Metrics

| Metric | Target | Measurement |
|--------|--------|-------------|
| **Installation success rate** | >98% | Install script success on 3 platforms (Linux, macOS, Windows) |
| **First-time user setup time** | <5 min | Wizard completes, agent responds to "hello" |
| **Multi-platform test coverage** | >80% | % of code paths tested on Linux + macOS + Windows |
| **Security audit findings** | 0 critical | Annual audit by external security firm |
| **Dependency freshness** | <3 months | Max age of transitive dependencies in uv.lock |
| **Platform stability** | >99.5% uptime | Gateway test harness (20+ adapters) under load |
| **Skill discoverability** | 100+ bundled + 50+ hub | User satisfaction >4/5 in skill search |
| **Session search latency** | <500ms | FTS5 query on 1000-turn session |

---

## Technical Constraints

1. **Python 3.11–3.13**: Rust transitives (pydantic-core) lack cp314 wheels; cap at <3.14 until released
2. **OpenAI-compatible APIs only**: No native provider SDKs in core dependencies; all providers accessed via chat_completions or messages endpoints
3. **No database migrations at runtime**: SQLite schema mutations must be backward-compatible or must ship with migration scripts in `hermes_cli/migrations/`
4. **No breaking API changes without deprecation**: Tools, toolsets, skill SKILL.md schema, and config.yaml keys must be stable; announce changes 2 releases ahead
5. **Skill authors are not MLEs**: SKILL.md prose must be follow-able by average LLM agents; avoid assuming deep Python or ML knowledge
6. **Memory providers are plugins, not built-in**: New memory backends ship as standalone repos; in-tree providers (honcho, etc.) get bug fixes only

---

## Open Design Decisions

None currently — all PDR items are either implemented or have a phase assignment.

---

## References

- **Architecture**: See `docs/system-architecture.md`
- **Code standards**: See `docs/code-standards.md`
- **Codebase map**: See `docs/codebase-summary.md`
- **Contributing**: See `CONTRIBUTING.md` in repo root
- **Deployment**: See `docs/deployment-guide.md`
