# Hermes Agent — Deployment Guide

## Quick Start by Platform

### Local Development (Linux/macOS/WSL2)

```bash
# Clone and setup
git clone https://github.com/NousResearch/hermes-agent.git
cd hermes-agent

# Create venv with Python 3.11
uv venv venv --python 3.11
export VIRTUAL_ENV="$(pwd)/venv"

# Install with all extras
uv pip install -e ".[all,dev]"

# Configure
mkdir -p ~/.hermes/{cron,sessions,logs,memories,skills}
cp cli-config.yaml.example ~/.hermes/config.yaml
touch ~/.hermes/.env
echo "OPENROUTER_API_KEY=***" >> ~/.hermes/.env

# Run
hermes setup              # Interactive wizard
hermes chat -q "Hello"    # Test
hermes doctor             # Verify setup
```

### Local Installation (Linux/macOS/WSL2)

```bash
# One-liner installer
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash

# After install
source ~/.bashrc           # or ~/.zshrc
hermes                     # Start chatting
hermes model               # Choose LLM provider
hermes setup               # Configure everything
```

### Windows (Native PowerShell)

```powershell
# One-liner installer (no admin required)
iex (irm https://hermes-agent.nousresearch.com/install.ps1)

# After install
$env:PATH                  # Verify %LOCALAPPDATA%\hermes\bin in PATH
hermes                     # Start chatting
hermes model               # Choose LLM provider
hermes setup               # Configure everything
```

**What the installer does:**
- Downloads & installs uv (Python package manager)
- Installs Python 3.11 if missing
- Installs Node.js 20+ (for browser tools)
- Installs ripgrep, ffmpeg (bundled tools)
- On Windows: bundles MinGit (~45 MB, isolated to %LOCALAPPDATA%\hermes\git)

### Android / Termux

See [Termux guide](https://hermes-agent.nousresearch.com/docs/getting-started/termux).

```bash
# Manual setup in Termux
pkg install python git nodejs
pip install hermes-agent[termux]  # Curated subset (no voice deps)
hermes setup
```

---

## Docker Deployment

### Single Container (Local)

```bash
# Build locally
docker build -t hermes-agent .

# Run with persistent volume
docker run -it \
  -v hermes-data:/root/.hermes \
  -e OPENROUTER_API_KEY=*** \
  hermes-agent \
  hermes chat
```

### Docker Compose (Dev Stack)

```bash
# Start stack
docker-compose up -d

# View logs
docker-compose logs -f hermes

# Stop
docker-compose down
```

**docker-compose.yml** includes:
- Hermes agent container
- Telegram webhook listener (optional)
- Discord bot runner (optional)
- PostgreSQL for session store (optional)

### Docker Compose (Windows)

```powershell
# Use Windows-specific overrides
docker-compose -f docker-compose.yml -f docker-compose.windows.yml up -d
```

### Production Deployment

```yaml
# docker-compose.prod.yml
version: "3.9"

services:
  hermes-gateway:
    image: ghcr.io/nousresearch/hermes-agent:v0.16.0
    restart: always
    environment:
      HERMES_CONFIG: /config/config.yaml
      OPENROUTER_API_KEY: ${OPENROUTER_API_KEY}
      TELEGRAM_TOKEN: ${TELEGRAM_TOKEN}
    volumes:
      - /opt/hermes/config:/config:ro
      - /opt/hermes/data:/root/.hermes
    ports:
      - "8000:8000"  # Gateway HTTP server
    healthcheck:
      test: ["CMD", "hermes", "doctor"]
      interval: 60s
      timeout: 10s
      retries: 3
    deploy:
      resources:
        limits:
          cpus: "2"
          memory: 2G
        reservations:
          cpus: "1"
          memory: 1G
```

Deploy with:
```bash
docker-compose -f docker-compose.prod.yml up -d
docker-compose logs -f hermes-gateway
```

---

## Nix Flake Deployment

### Development Shell

```bash
# Enter Nix environment (installs deps automatically)
nix flake update
nix develop

# Inside shell, all tools available
hermes --version
pytest tests/
npm run build
```

### System Installation (NixOS)

```nix
# flake.nix or configuration.nix
{
  inputs.hermes-agent.url = "github:NousResearch/hermes-agent";
  
  outputs = { hermes-agent, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        hermes-agent.nixosModules.default
        {
          services.hermes-agent = {
            enable = true;
            package = hermes-agent.packages.x86_64-linux.default;
            config = {
              model = "openrouter/gpt-4";
              terminal_backend = "local";
            };
          };
        }
      ];
    };
  };
}
```

Apply with:
```bash
sudo nixos-rebuild switch --flakes .#myhost
```

### Building Nix Package

```bash
# Build for current system
nix build .#hermes-agent

# Build for specific system
nix build --system x86_64-linux .#hermes-agent

# Output in ./result/
./result/bin/hermes --version
```

---

## Pip / uv Installation

### Standard Install (Latest)

```bash
# uv (recommended — faster)
uv pip install hermes-agent

# OR pip
pip install hermes-agent

# Verify
hermes version
hermes doctor
```

### Install with Extras

```bash
# Messaging platforms (Telegram, Discord, Slack, etc.)
uv pip install 'hermes-agent[messaging]'

# Voice (STT/TTS)
uv pip install 'hermes-agent[voice]'

# Browser automation
uv pip install 'hermes-agent[browser]'

# All extras
uv pip install 'hermes-agent[all]'

# Minimal (just core)
uv pip install hermes-agent
```

### Platform-Specific Extras

```bash
# Termux (Android)
uv pip install 'hermes-agent[termux]'

# macOS (Apple Reminders, iMessage, etc.)
uv pip install 'hermes-agent[apple]'

# Headless Linux (no voice)
uv pip install 'hermes-agent[messaging,cli]'
```

### Development Install

```bash
# Clone repo
git clone https://github.com/NousResearch/hermes-agent.git
cd hermes-agent

# Editable install with dev extras
uv pip install -e ".[all,dev]"

# Run tests
pytest tests/ -v

# Run linter
ruff check .
ruff format .
```

---

## Configuration

### Initial Setup

Run the interactive wizard:
```bash
hermes setup
```

This guides you through:
1. **Provider selection** (Nous Portal, OpenRouter, custom endpoint)
2. **Model selection** (from 200+ available)
3. **Terminal backend** (local, Docker, SSH, etc.)
4. **Tool selection** (which tools to enable)
5. **Skill activation** (which skills to load)

### Configuration File

Edit `~/.hermes/config.yaml`:

```yaml
# LLM provider
model: openrouter/nous-hermes-2-7b
provider: openrouter
context_limit: 4096
temperature: 0.7

# Terminal backend
terminal_backend: local          # local, docker, ssh, singularity, modal, daytona
terminal_docker_image: python:3.11

# Toolsets (which tools available)
toolsets:
  - web
  - terminal
  - file
  - browser

# Skills
skills:
  enabled_categories:
    - research
    - dev-tools
    - system
  
# Compression
compression:
  enabled: true
  keep_recent_turns: 5
  token_limit_threshold: 0.9

# Display
display:
  skin: default              # or: minimal, dark, nord, etc.
  show_timestamps: false
  tool_output_max_lines: 100

# Gateway (if running messaging)
gateway:
  host: 0.0.0.0
  port: 8000
  platforms:
    - telegram
    - discord
  # Platform-specific configs below
  telegram:
    token: ${TELEGRAM_TOKEN}
    webhook_url: https://myhost.com/webhook/telegram
```

### Environment Variables

Create `~/.hermes/.env`:

```bash
# LLM APIs
OPENROUTER_API_KEY=***
ANTHROPIC_API_KEY=***
OPENAI_API_KEY=***

# Messaging platforms
TELEGRAM_TOKEN=***
DISCORD_TOKEN=***
SLACK_BOT_TOKEN=***
SLACK_SIGNING_SECRET=***

# Tools
FIRECRAWL_API_KEY=***
EXA_API_KEY=***

# TTS/STT
ELEVENLABS_API_KEY=***
MISTRAL_API_KEY=***

# Memory providers
HONCHO_API_KEY=***
MEM0_API_KEY=***

# Nous Portal (OAuth)
NOUS_CLIENT_ID=***
NOUS_CLIENT_SECRET=***
```

Never commit `.env` to git; it's in `.gitignore` by default.

---

## Running the Gateway

### CLI Gateway (Simple)

```bash
# Start gateway with configured platforms
hermes gateway

# With verbose logging
hermes gateway --log-level debug

# Specific platforms only
hermes gateway --platforms telegram,discord
```

### Daemon Mode (systemd)

```bash
# Create service file
sudo tee /etc/systemd/system/hermes-gateway.service > /dev/null <<EOF
[Unit]
Description=Hermes Agent Gateway
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=hermes
WorkingDirectory=/home/hermes
ExecStart=/home/hermes/.local/bin/hermes gateway
Restart=always
RestartSec=10s

[Install]
WantedBy=multi-user.target
EOF

# Enable & start
sudo systemctl daemon-reload
sudo systemctl enable hermes-gateway
sudo systemctl start hermes-gateway
sudo systemctl status hermes-gateway

# View logs
sudo journalctl -u hermes-gateway -f
```

### Daemonize on Windows

```powershell
# Create scheduled task to auto-start gateway
$action = New-ScheduledTaskAction -Execute "pythonw.exe" `
  -Argument "C:\Users\%USERNAME%\AppData\Local\hermes\bin\hermes.exe gateway"
$trigger = New-ScheduledTaskTrigger -AtLogOn
Register-ScheduledTask -TaskName "Hermes Gateway" -Action $action -Trigger $trigger -RunLevel Highest
```

---

## Platform-Specific Setup

### Telegram

1. Create bot via [@BotFather](https://t.me/botfather) → `/newbot`
2. Copy token
3. Add to config:
   ```yaml
   telegram:
     token: ${TELEGRAM_TOKEN}
     webhook_url: https://myhost.com/webhook/telegram
   ```
4. Set webhook:
   ```bash
   hermes gateway  # Automatically registers webhook
   ```

### Discord

1. Create app at [Discord Developer Portal](https://discord.com/developers/applications)
2. Create bot, copy token
3. Configure intents: Message Content Intent required
4. Add to config:
   ```yaml
   discord:
     token: ${DISCORD_TOKEN}
   ```
5. Invite to server with permissions: Send Messages, Read Messages, Embed Links

### Slack

1. Create app at [Slack API](https://api.slack.com/apps)
2. Enable Bot Token Scopes: chat:write, files:read
3. Copy bot token & signing secret
4. Add to config:
   ```yaml
   slack:
     bot_token: ${SLACK_BOT_TOKEN}
     signing_secret: ${SLACK_SIGNING_SECRET}
   ```
5. Subscribe to events: app_mention, message.im

### WhatsApp

1. Create business account on Meta
2. Get access token
3. Install Node.js bridge (Baileys):
   ```bash
   npm install
   # WhatsApp bridge auto-starts
   ```
4. Scan QR code with WhatsApp app
5. Add to config:
   ```yaml
   whatsapp:
     # Auto-configured after QR scan
   ```

---

## Monitoring & Maintenance

### Health Checks

```bash
# Check all systems
hermes doctor

# Check specific component
hermes doctor --check config
hermes doctor --check api
hermes doctor --check gateway

# Output
# ✅ Python 3.11.7
# ✅ uv installed
# ✅ Config valid
# ✅ .env readable
# ✅ Gateway running on port 8000
# ⚠️  Skills: 5 bundled, 3 optional available
# ❌ Telegram: token missing (set in .env)
```

### Logs

All logs written to `~/.hermes/logs/`:

```bash
# View recent logs
tail -f ~/.hermes/logs/hermes.log

# View gateway logs (if running separately)
tail -f ~/.hermes/logs/gateway.log

# Search for errors
grep ERROR ~/.hermes/logs/*.log

# JSON-formatted logs (for aggregation)
cat ~/.hermes/logs/hermes.jsonl | jq '.level' | sort | uniq -c
```

### Database Maintenance

```bash
# Check session database integrity
hermes doctor --check database

# Vacuum SQLite (reclaim space)
python3 -c "
import sqlite3
conn = sqlite3.connect(Path.home() / '.hermes/state.db')
conn.execute('VACUUM')
conn.close()
print('Vacuumed!')
"

# Export sessions (backup)
python3 -c "
import sqlite3
import json
conn = sqlite3.connect(Path.home() / '.hermes/state.db')
sessions = conn.execute('SELECT * FROM sessions').fetchall()
print(json.dumps(sessions, indent=2))
"
```

### Cron Jobs

List scheduled jobs:
```bash
hermes cron list

# Example output:
# ID  Schedule      Prompt                       Status
# 1   0 9 * * *     Daily standup summary        ✅ Last: today 9:00
# 2   0 * * * *     Hourly email check           ✅ Last: now
# 3   invalid       Bad cron syntax              ❌ Parse error
```

Create job:
```bash
hermes cron create "0 9 * * 1" "Generate weekly summary and send to Slack"
```

Delete job:
```bash
hermes cron delete 1
```

---

## Scaling Considerations

### Single Instance (Recommended for <10K users)
- Single Python process
- SQLite local database
- Single gateway instance
- All tools run locally

**Setup**:
```bash
hermes gateway --platforms telegram,discord,slack
```

### Multi-Instance with Shared State (10K–1M users)
- Multiple gateway instances (load balanced)
- PostgreSQL for shared session state
- Shared skill/memory directories (NFS mount)
- Distributed task queue (Redis + Celery) for tools

**Setup** (TBD in v0.19):
```yaml
# config.yaml
database:
  type: postgresql
  host: db.example.com
  dbname: hermes_prod

tool_execution:
  backend: celery
  broker: redis://queue.example.com:6379

skills:
  storage: nfs
  mount: /mnt/hermes-skills
```

### Serverless Deployment (Variable Load)

Use Modal or Daytona:
```bash
# Modal
uv pip install 'hermes-agent[modal]'
hermes --terminal-backend modal --gateway

# Daytona
uv pip install 'hermes-agent[daytona]'
hermes --terminal-backend daytona --gateway
```

Benefits:
- Auto-scaling (cold start <10s)
- Pay per invocation
- Persistent storage (Daytona) or session restore

---

## Backup & Disaster Recovery

### Backup Strategy

```bash
# Daily backup (cron job)
#!/bin/bash
BACKUP_DIR="/mnt/backups/hermes-$(date +%Y%m%d)"
mkdir -p "$BACKUP_DIR"

# SQLite session database
cp ~/.hermes/state.db "$BACKUP_DIR/"

# Config + .env
cp ~/.hermes/config.yaml "$BACKUP_DIR/"
cp ~/.hermes/.env "$BACKUP_DIR/" 2>/dev/null || true

# Memory + skills
cp -r ~/.hermes/memories "$BACKUP_DIR/"
cp -r ~/.hermes/skills "$BACKUP_DIR/"

echo "Backup created: $BACKUP_DIR"
```

### Restore from Backup

```bash
RESTORE_DIR="/mnt/backups/hermes-20250615"

# Stop gateway
hermes doctor --kill-gateway

# Restore files
cp "$RESTORE_DIR/state.db" ~/.hermes/
cp "$RESTORE_DIR/config.yaml" ~/.hermes/
cp "$RESTORE_DIR/.env" ~/.hermes/
cp -r "$RESTORE_DIR/memories" ~/.hermes/
cp -r "$RESTORE_DIR/skills" ~/.hermes/

# Restart
hermes gateway
```

---

## Troubleshooting

### Gateway Won't Start

```bash
# Check logs
hermes doctor

# Check port conflict
lsof -i :8000  # Gateway default port

# Check config validity
python3 -c "import yaml; yaml.safe_load(open(Path.home()/.hermes/config.yaml))"

# Check Python version
python3 --version  # Must be 3.11+
```

### Telegram Messages Not Received

```bash
# Check token
hermes doctor --check telegram

# Verify webhook URL
curl https://api.telegram.org/bot${TELEGRAM_TOKEN}/getWebhookInfo

# Restart gateway
hermes doctor --kill-gateway && hermes gateway
```

### High Memory Usage

```bash
# Check active sessions
hermes doctor --sessions

# Compress old sessions
hermes sessions compress --keep-recent 10

# Check for tool leaks
hermes doctor --check tools
```

### Slow Session Search (FTS5)

```bash
# Rebuild search index
python3 -c "
import sqlite3
from pathlib import Path
conn = sqlite3.connect(Path.home() / '.hermes/state.db')
conn.execute('REINDEX fts5_messages')
conn.close()
print('Index rebuilt!')
"
```

---

## References

- **Project Overview**: See `docs/project-overview-pdr.md`
- **Architecture**: See `docs/system-architecture.md`
- **Code Standards**: See `docs/code-standards.md`
- **Contributing**: See `CONTRIBUTING.md` in repo root
- **Official Docs**: [hermes-agent.nousresearch.com](https://hermes-agent.nousresearch.com)
