# Hermes Agent — Project Roadmap

## Version History & Releases

| Version | Status | Release Date | Key Features |
|---------|--------|--------------|--------------|
| **0.13** | ✅ Released | Q4 2024 | Core agent loop, multi-provider support, SQLite sessions, basic tools |
| **0.14** | ✅ Released | Q1 2025 | CLI overhaul, skill system, memory providers, 10+ platforms |
| **0.15** | ✅ Released | Q2 2025 | TUI (React + Ink), Desktop (Electron), context compression |
| **0.16** | ✅ Current | Q2 2025 | Web Dashboard, 20+ platforms, skill hub, cron automation |
| **0.17** | 📋 Planned | Q3 2025 | Autonomous skill creation, improved memory, batch trajectory |
| **0.18–0.20** | 🔮 Future | 2026 | Advanced user modeling, performance tuning, enterprise features |

---

## Phase 1: Foundation (v0.13–0.15) — ✅ COMPLETE

**Status**: All items shipped.

### Accomplishments

#### Agent Core
- ✅ Multi-turn conversation loop (run_agent.py)
- ✅ Multi-provider support (OpenAI-compatible APIs)
- ✅ Tool orchestration with self-registering registry
- ✅ Error classification & retry logic
- ✅ Token budget management

#### Storage & Sessions
- ✅ SQLite session database with WAL
- ✅ FTS5 full-text search
- ✅ Session titles and routing
- ✅ Cross-platform config (~/.hermes/)

#### CLI & Interfaces
- ✅ Interactive TUI (prompt_toolkit)
- ✅ Slash commands with autocomplete
- ✅ Setup wizard (provider selection, model choice)
- ✅ Doctor diagnostics

#### Core Tools
- ✅ Terminal (local PTY)
- ✅ File operations (read, write, patch)
- ✅ Web search & extraction
- ✅ Vision analysis
- ✅ Session search

#### Gateway & Messaging
- ✅ Telegram, Discord, Slack adapters
- ✅ Multi-user session isolation
- ✅ Message routing & delivery

---

## Phase 2: Extensibility (v0.16–0.18) — IN PROGRESS

**Status**: v0.16 shipped; v0.17 in development.

### v0.16 — ✅ SHIPPED (Current)

#### Skill System
- ✅ Bundled skills (80+ across 18 categories)
- ✅ Optional official skills
- ✅ Skill Hub (search, install, manage)
- ✅ Platform-specific gating (macOS, Linux, Windows)
- ✅ Toolset-aware activation (fallback_for_toolsets, requires_toolsets)
- ✅ Setup-on-load metadata (secure env var collection)
- ✅ Skill authoring standards (description <60 chars, tool references, etc.)

#### Frontends
- ✅ TUI (React 19 + Ink, stdio JSON-RPC to gateway)
- ✅ Desktop (Electron 40 + React 19, WebSocket + IPC)
- ✅ Web Dashboard (React 19 + React Router 7, OAuth + session-token)
- ✅ i18n (19 languages across all frontends)

#### Additional Platforms
- ✅ Signal, Matrix, WeChat, Feishu, Email, SMS
- ✅ 20+ platform adapters total

#### Memory Providers
- ✅ Honcho (dialectic user modeling)
- ✅ Mem0, Supermemory, Byterover, Hindsight, Holographic, OpenViking, RetainDB
- ✅ Pluggable provider ABC
- ✅ Prefetch + sync lifecycle

#### Advanced Features
- ✅ Context compression (summarize old turns on token limit)
- ✅ Cron scheduler (natural-language job creation)
- ✅ Code execution sandbox (with API key stripping)
- ✅ Image generation (FAL, OpenAI)
- ✅ Text-to-speech (edge-tts, ElevenLabs, OpenAI, MiniMax, Mistral)
- ✅ Subagent delegation (parallel task execution via RPC)

#### Gateway Enhancements
- ✅ Graceful shutdown with in-flight message handling
- ✅ Platform-specific health checks
- ✅ Multi-platform concurrent message delivery

#### Infrastructure
- ✅ Docker multi-arch (linux/amd64, arm64)
- ✅ Nix flake (x86_64-linux, aarch64-linux, aarch64-darwin)
- ✅ Windows native installer (PowerShell)
- ✅ Termux support ([termux] extra, curated deps)

### v0.17 — 🔨 IN DEVELOPMENT

#### Autonomous Skill Creation
- [ ] Extract skill opportunities from conversation turns
- [ ] Generate SKILL.md skeleton from experience
- [ ] Self-improve existing skills based on usage patterns
- [ ] Store agent-created skills in ~/.hermes/skills/agent-created/

#### Advanced Memory
- [ ] User preference persistence (likes, dislikes, communication style)
- [ ] Automatic memory nudges (periodic reminders to review + update)
- [ ] Cross-session memory anchoring (reference past conclusions)
- [ ] Memory conflict resolution (when LLM revises a conclusion)

#### Batch Trajectory Generation
- [ ] Parallel trajectory generation for training data
- [ ] Trajectory compression for next-gen tool-calling models
- [ ] Export to HuggingFace Datasets format
- [ ] Integration with mini-swe tasks

#### Performance Improvements
- [ ] Streaming response chunking (deliver partial results early)
- [ ] Tool result caching (avoid redundant expensive calls)
- [ ] Prompt builder caching (reuse system prompt if no skill changes)
- [ ] FTS5 index optimization (fast search on 10K+ sessions)

#### Observability
- [ ] OpenTelemetry integration (traces, metrics, logs)
- [ ] Structured logging (JSON format for log aggregators)
- [ ] Prometheus metrics (token usage, API latency, error rates)
- [ ] Live dashboard (agent health, platform status, skill usage)

### v0.18 — 🔮 PLANNED

#### Advanced User Modeling
- [ ] Honcho dialectic refinement (multi-round user profile updates)
- [ ] Communication style inference (formal vs casual, verbose vs terse)
- [ ] Domain expertise detection (knows Python, novice at math)
- [ ] Long-term preference learning (dislikes shell scripts, prefers Python)

#### Enterprise Features (TBD)
- [ ] Multi-tenant support (org-scoped config, role-based access)
- [ ] SSO integration (OIDC, SAML, LDAP)
- [ ] Audit logging (who did what, when)
- [ ] Advanced permission model (which users can use which tools/skills)

#### Research Capabilities
- [ ] Trajectory quality metrics (success rate, token efficiency, human preference)
- [ ] A/B testing framework (compare prompt variations, memory providers)
- [ ] Behavioral analysis (learning curve, preference stability)

---

## Phase 3: Intelligence & Scale (v0.19–0.21) — PLANNED

### v0.19 — 🔮 PLANNED

#### High-Throughput Gateway
- [ ] Connection pooling for platform APIs
- [ ] Rate limit awareness (adaptive backoff)
- [ ] Message batching (aggregate small deliveries)
- [ ] Stress test: 100+ concurrent users

#### Advanced Search
- [ ] Semantic search (embed sessions, retrieve by meaning not keywords)
- [ ] Temporal search (find turns from specific dates)
- [ ] Tool-specific search (find turns that used terminal tool)
- [ ] Cross-user search (if multi-tenant)

#### Self-Improving Loop
- [ ] Skill usage feedback loop (measure effectiveness)
- [ ] Model evaluation (track response quality per model)
- [ ] Provider selection ML (predict best provider per query type)
- [ ] Prompt variant A/B testing

### v0.20 — 🔮 PLANNED

#### Mobile Support
- [ ] iOS app (WebSocket + native UI)
- [ ] Android app (Kotlin, WebSocket client)
- [ ] Cross-platform state sync (sessions, memory, skills)

#### Advanced Automation
- [ ] Conditional job execution (if previous job succeeded, then run next)
- [ ] Workflow definitions (multi-step pipelines in natural language)
- [ ] Schedule templates (daily standup, weekly summary, monthly audit)

### v0.21 — 🔮 PLANNED

#### Research & Training
- [ ] Trajectory dataset pipeline (generate 10K+ diverse turns)
- [ ] Instruction tuning (train models on captured tool-calling patterns)
- [ ] Evaluation benchmarks (compare against baseline models)
- [ ] Model distillation (compress to smaller, faster models)

---

## Phase 4: Production & Enterprise (v0.22+) — FUTURE

### High Availability
- [ ] Multi-instance gateway (load balancer, shared session store)
- [ ] Database replication (PostgreSQL for scaling)
- [ ] CDN for static assets (Web Dashboard, Docusaurus site)

### Enterprise Licensing
- [ ] License key validation (server-side)
- [ ] Feature gating (enterprise-only features locked behind license)
- [ ] Usage tracking (accurate billing per user/platform)
- [ ] Support SLAs (guaranteed response time)

### Compliance & Security
- [ ] HIPAA compliance (if handling health data)
- [ ] GDPR data deletion (right to be forgotten)
- [ ] SOC 2 audit (security controls verification)
- [ ] Penetration testing (annual third-party assessment)

---

## Recurring Maintenance Tasks

### Every Release
- [ ] Update CHANGELOG.md
- [ ] Bump version in pyproject.toml
- [ ] Run full test suite (CI blocks if <75% coverage)
- [ ] Update skill index for hub
- [ ] Create release notes with migration guide (if breaking)

### Quarterly
- [ ] Dependency audit (uv outdated, check for vulns)
- [ ] Supply-chain review (verify all pins, new CVEs)
- [ ] Performance profiling (identify bottlenecks)
- [ ] User feedback synthesis (Discord, GitHub issues)

### Annually
- [ ] Security audit (third-party firm)
- [ ] Architecture review (scale readiness, tech debt assessment)
- [ ] Roadmap revision (based on usage data, user requests)
- [ ] Platform compatibility testing (new OS versions, Python releases)

---

## Success Metrics

### User Adoption
- [ ] Installation count (PyPI, Homebrew, Docker Hub)
- [ ] Monthly active users (identified via telemetry opt-in)
- [ ] Skill marketplace engagement (downloads, ratings, forks)
- [ ] Community contributions (PRs, skill submissions, plugins)

### Product Quality
- [ ] Test coverage (>75% line coverage on core)
- [ ] Uptime (>99.5% for cloud deployments)
- [ ] Security issues resolved <7 days
- [ ] Performance benchmarks (token/sec, latency p99)

### Business Metrics (if applicable)
- [ ] Support ticket volume (trend downward with better docs)
- [ ] Customer retention (>90% month-over-month)
- [ ] Net Promoter Score (>50)
- [ ] Revenue (if moving to commercial model)

---

## Known Limitations & Future Work

### Current Limitations
1. **No multi-tenant built-in** — each user runs own agent instance
2. **Memory providers are plugins** — no in-tree additions (architectural decision)
3. **Context window fixed** — no dynamic model selection based on turn length
4. **Single-turn optimization** — agent can't easily replan mid-conversation
5. **Limited voice support** — STT/TTS available but not optimized for voice-first UX

### Future Improvements
1. **Distributed agent execution** — run multiple agents in parallel, combine results
2. **Explicit long-term planning** — agent states multi-step goals, tracks progress
3. **Skill composition** — automatically chain skills to solve complex tasks
4. **Cross-platform skill sync** — skills update live across all running instances
5. **Hardware acceleration** — GPU support for vision models, quantized LLMs

---

## Dependencies on External Projects

| Dependency | Status | Risk | Notes |
|------------|--------|------|-------|
| **OpenAI SDK** | ✅ Stable | Low | Exact pin (2.24.0); migration path if needed |
| **discord.py** | ✅ Active | Low | Well-maintained; exact pin (2.7.1) |
| **python-telegram-bot** | ✅ Active | Low | Stable API; exact pin (22.6) |
| **Pydantic** | ✅ Stable | Low | Exact pin (2.13.4); used for validation |
| **LiteLLM** | ❌ Removed | N/A | Supply chain incident (2026-03); removed from [all] extra |
| **Honcho** | ✅ Active | Low | Dialectic user modeling; exact pin (2.0.1) |
| **prompt_toolkit** | ✅ Stable | Low | TUI library; exact pin (3.0.52) |

---

## Contingency Plans

### If Nous Research dissolves
- MIT license ensures community can fork and continue
- All dependencies pinned to exact versions; reproducible builds
- Documentation sufficient for 3rd-party maintenance

### If OpenAI closes API
- Agent already supports 200+ models via OpenRouter
- Migration to Anthropic, NVIDIA NIM, or local LLM is configuration change only

### If a platform discontinues API (e.g., Telegram)
- BasePlatformAdapter ABC makes it easy to remove adapter
- Gateway still works for remaining platforms
- Users notified with deprecation period

---

## References

- **Project Overview & PDR**: See `docs/project-overview-pdr.md`
- **Architecture**: See `docs/system-architecture.md`
- **Codebase Map**: See `docs/codebase-summary.md`
- **Code Standards**: See `docs/code-standards.md`
- **Contributing**: See `CONTRIBUTING.md` in repo root
