# Hermes Agent — System Architecture

## High-Level Component Diagram

```mermaid
graph TB
    subgraph User["User Interfaces"]
        CLI["CLI/TUI<br/>(prompt_toolkit)"]
        DTUI["Desktop TUI<br/>(Electron + React)"]
        WEB["Web Dashboard<br/>(React + React Router)"]
    end
    
    subgraph Core["Agent Core"]
        AIAgent["AIAgent<br/>Conversation Loop"]
        PromptBuilder["Prompt Builder<br/>(Skills, Memory, Context)"]
        Compressor["Context Compressor<br/>(Token Budget)"]
        ToolRegistry["Tool Registry<br/>(Self-Registering)"]
    end
    
    subgraph Tools["Tool Implementations"]
        Terminal["Terminal<br/>(6 backends)"]
        Files["File Operations<br/>(read, write, patch)"]
        Web["Web<br/>(search, extract)"]
        Vision["Vision<br/>(analyze images)"]
        Skills["Skills<br/>(load, search)"]
        Memory["Memory<br/>(sync, prefetch)"]
        Cron["Cron<br/>(schedule jobs)"]
        Delegate["Delegate<br/>(spawn agents)"]
    end
    
    subgraph Gateway["Messaging Gateway"]
        GatewayRunner["Gateway Runner<br/>(Platform Lifecycle)"]
        SessionMgr["Session Manager<br/>(Context, Reset Policy)"]
        PlatformAdapters["20+ Platform Adapters<br/>(Telegram, Discord, etc.)"]
    end
    
    subgraph Storage["Persistence"]
        SQLite["SQLite<br/>(sessions, FTS5 search)"]
        UserHome["~/.hermes/<br/>(config, skills, memory)"]
    end
    
    subgraph LLM["LLM Providers"]
        OpenAI["OpenAI<br/>API"]
        OpenRouter["OpenRouter<br/>(200+ models)"]
        NousPortal["Nous Portal<br/>(OAuth)"]
        Custom["Custom<br/>Endpoints"]
    end
    
    CLI -->|JSON-RPC| AIAgent
    DTUI -->|WebSocket| GatewayRunner
    WEB -->|WebSocket| GatewayRunner
    
    AIAgent -->|prompt + tools| PromptBuilder
    AIAgent -->|tool calls| ToolRegistry
    AIAgent -->|token limit| Compressor
    ToolRegistry --> Terminal
    ToolRegistry --> Files
    ToolRegistry --> Web
    ToolRegistry --> Vision
    ToolRegistry --> Skills
    ToolRegistry --> Memory
    ToolRegistry --> Cron
    ToolRegistry --> Delegate
    
    AIAgent -->|API call| LLM
    
    GatewayRunner -->|message routing| SessionMgr
    SessionMgr -->|run turn| AIAgent
    GatewayRunner -->|platform dispatch| PlatformAdapters
    
    AIAgent -->|persist| SQLite
    AIAgent -->|load| SQLite
    
    Skills -->|discover| UserHome
    Memory -->|sync| UserHome
    PromptBuilder -->|load config| UserHome
```

---

## Core Agent Conversation Loop

```mermaid
sequenceDiagram
    participant User
    participant CLI as CLI / TUI
    participant Agent as AIAgent
    participant Prompt as PromptBuilder
    participant LLM as LLM API
    participant Tools as ToolRegistry
    participant DB as SQLite
    
    User->>CLI: Send message
    CLI->>Agent: run_agent_loop(messages)
    
    Agent->>Prompt: Build system prompt<br/>(skills, memory, context)
    Prompt-->>Agent: system_prompt
    
    Agent->>LLM: Call with messages<br/>+ tools + system prompt
    LLM-->>Agent: response (tool_calls or text)
    
    alt Tool Calls Present
        Agent->>Tools: Dispatch each tool call
        loop For each tool
            Tools->>Tools: Execute handler
            Tools-->>Agent: tool_result (JSON)
            Agent->>Agent: Add result to messages
        end
        Agent->>LLM: Call again with results
        LLM-->>Agent: New response
    else Text Response
        Note over Agent: Final response ready
    end
    
    Agent->>DB: Persist session + all turns
    Agent-->>CLI: Return final_response
    CLI-->>User: Display response
```

---

## Message Flow: Gateway → Agent → Response

```mermaid
sequenceDiagram
    participant Platform as Telegram / Discord / etc.
    participant Adapter as PlatformAdapter
    participant Gateway as GatewayRunner
    participant Session as SessionManager
    participant Agent as AIAgent
    participant Delivery as Delivery Service
    
    Platform->>Adapter: Incoming message<br/>(webhook or polling)
    Adapter->>Gateway: Parse + enqueue message
    
    Gateway->>Session: Route to session<br/>(by user_id)
    Session->>Session: Load context + reset policy
    Session->>Agent: run_agent_loop(context + msg)
    
    Agent->>Agent: Run full turn loop<br/>(model call, tools)
    Agent-->>Session: Return response
    
    Session->>Delivery: Format for platform
    Delivery->>Platform: Send via adapter
    
    Platform-->>User: Message displayed
```

---

## Tool Registration & Dispatch

```mermaid
graph LR
    subgraph Discovery["Import Time"]
        Reg1["tool_a.py<br/>registry.register(...)"]
        Reg2["tool_b.py<br/>registry.register(...)"]
        Init["model_tools.py<br/>import all tools"]
        
        Reg1 --> Registry["Central Registry<br/>(name → schema/handler)"]
        Reg2 --> Registry
        Init -.->|triggers| Reg1
        Init -.->|triggers| Reg2
    end
    
    subgraph Execution["Turn Time"]
        ToolDefs["Get definitions<br/>(all schemas)"]
        Prompt["Inject into system prompt"]
        Call["LLM generates tool_calls"]
        Dispatch["Dispatch<br/>(name → handler)"]
        Result["Execute handler<br/>(args)"]
        
        Registry -->|export| ToolDefs
        ToolDefs --> Prompt
        Prompt --> Call
        Call --> Dispatch
        Dispatch --> Result
    end
```

---

## Skill Loading Pipeline

```mermaid
graph TB
    subgraph Sources["Skill Sources"]
        Bundled["skills/<br/>bundled + ship"]
        Optional["optional-skills/<br/>official, opt-in"]
        UserHome["~/.hermes/skills/<br/>hub-installed"]
        ProjectLocal["./.hermes/skills/<br/>project-local"]
    end
    
    subgraph Discovery["discover_skills()"]
        ScanAll["Scan all sources"]
        ParseFM["Parse SKILL.md<br/>frontmatter"]
        ValidateFM["Validate metadata<br/>(name, version, etc.)"]
    end
    
    subgraph Filter["Filtering<br/>(build_skills_system_prompt)"]
        GatePlatform["Gate by platform<br/>(skills can declare<br/>platforms: macos, linux)"]
        GateToolsets["Gate by toolsets<br/>(fallback_for_toolsets,<br/>requires_toolsets)"]
        SortPriority["Sort by priority<br/>(bundled > official > hub)"]
    end
    
    subgraph Inject["System Prompt"]
        PromptText["Inject filtered<br/>skill instructions<br/>into system prompt"]
        Deliver["Deliver to LLM<br/>with tool definitions"]
    end
    
    Bundled --> ScanAll
    Optional --> ScanAll
    UserHome --> ScanAll
    ProjectLocal --> ScanAll
    
    ScanAll --> ParseFM
    ParseFM --> ValidateFM
    
    ValidateFM --> GatePlatform
    GatePlatform --> GateToolsets
    GateToolsets --> SortPriority
    
    SortPriority --> PromptText
    PromptText --> Deliver
```

---

## Memory Sync Lifecycle

```mermaid
sequenceDiagram
    participant Agent as AIAgent
    participant Provider as MemoryProvider<br/>(honcho, mem0, etc.)
    participant Backend as Memory Backend<br/>(e.g., Honcho API)
    
    Note over Agent,Provider: Turn Start
    Agent->>Provider: prefetch(session_id)
    Provider->>Backend: Fetch memories
    Backend-->>Provider: Memory objects
    Provider-->>Agent: Relevant memories
    Agent->>Agent: Inject into context
    
    Note over Agent,Provider: ... conversation turn ...
    
    Note over Agent,Provider: Turn End
    Agent->>Provider: sync_turn(turn)
    Provider->>Backend: POST messages<br/>+ tool calls + results
    Backend-->>Provider: Acknowledged
    Provider-->>Agent: Sync complete
    Agent->>Agent: Continue to next turn
```

---

## Terminal Backend Architecture

```mermaid
graph TB
    subgraph CLI["CLI Request"]
        UserCmd["User command:<br/>terminal tool"]
    end
    
    subgraph Dispatch["Backend Selection"]
        Config["config.yaml:<br/>terminal_backend"]
        Env["$HERMES_TERM_BACKEND<br/>env var"]
        Select["Select backend<br/>(local, docker, ssh, etc.)"]
    end
    
    subgraph Backends["Terminal Backends"]
        Local["LocalEnvironment<br/>(PTY, local subprocess)"]
        Docker["DockerEnvironment<br/>(container exec)"]
        SSH["SSHEnvironment<br/>(remote command)"]
        Singularity["SingularityEnvironment<br/>(container run)"]
        Modal["ModalEnvironment<br/>(serverless function)"]
        Daytona["DaytonaEnvironment<br/>(workspace API)"]
    end
    
    subgraph Common["BaseEnvironment ABC"]
        Run["run(cmd, cwd, env)"]
        Stream["Stream output"]
        Kill["Interrupt/kill"]
    end
    
    UserCmd --> Config
    UserCmd --> Env
    Config --> Select
    Env --> Select
    
    Select --> Local
    Select --> Docker
    Select --> SSH
    Select --> Singularity
    Select --> Modal
    Select --> Daytona
    
    Local --> Common
    Docker --> Common
    SSH --> Common
    Singularity --> Common
    Modal --> Common
    Daytona --> Common
```

---

## Platform Adapter Pattern

```mermaid
graph TB
    subgraph BasePlatform["BasePlatformAdapter ABC"]
        Init["__init__(config)"]
        Send["send_message(...)"]
        Listen["listen() → AsyncIterator"]
        Parse["_parse_message(...)"]
        Connect["connect() / disconnect()"]
    end
    
    subgraph Concrete["Concrete Implementations"]
        TG["TelegramAdapter"]
        DC["DiscordAdapter"]
        Slack["SlackAdapter"]
        WA["WhatsAppAdapter"]
        Matrix["MatrixAdapter"]
        Others["... 15+ others"]
    end
    
    subgraph Integration["Gateway Integration"]
        Registry["Platform Registry<br/>(name → class)"]
        GW["GatewayRunner"]
        Sessions["SessionManager"]
    end
    
    BasePlatform --> TG
    BasePlatform --> DC
    BasePlatform --> Slack
    BasePlatform --> WA
    BasePlatform --> Matrix
    BasePlatform --> Others
    
    TG --> Registry
    DC --> Registry
    Slack --> Registry
    WA --> Registry
    Matrix --> Registry
    Others --> Registry
    
    GW --> Registry
    GW --> Sessions
    Sessions -->|dispatch to| TG
    Sessions -->|dispatch to| DC
    Sessions -->|etc| Others
```

---

## Configuration & Setup Flow

```mermaid
sequenceDiagram
    participant User
    participant CLI as hermes setup
    participant Wizard as setup.py
    participant Config as config.py
    participant Auth as auth.py
    participant Disk as ~/.hermes/
    
    User->>CLI: Run first time
    CLI->>Wizard: Interactive wizard
    
    Wizard->>Wizard: Ask provider type
    alt Nous Portal
        Wizard->>Auth: OAuth flow
        Auth-->>Wizard: auth.json
    else OpenRouter
        Wizard->>User: Paste API key
        User-->>Wizard: api_key
    else Custom
        Wizard->>User: Ask endpoint + key
        User-->>Wizard: endpoint, key
    end
    
    Wizard->>Wizard: Ask model
    Wizard->>Wizard: Ask terminal backend
    Wizard->>Wizard: Select tools/toolsets
    
    Wizard->>Config: Write config.yaml
    Wizard->>Disk: Write ~/.hermes/
    Wizard->>Disk: Write ~/.hermes/.env
    
    Wizard-->>CLI: Setup complete
    CLI-->>User: Ready to chat!
```

---

## Context Compression Strategy

```mermaid
graph TB
    subgraph Messages["All messages in session"]
        Old["Old turns<br/>(50+)"]
        Recent["Recent turns<br/>(last 5)"]
        Current["Current turn"]
    end
    
    subgraph Budget["Token Budget Check"]
        Estimate["Estimate tokens:<br/>system prompt +<br/>all messages"]
        Check["Check against<br/>context_limit"]
    end
    
    subgraph Compress["Compression"]
        Summarize["Call auxiliary LLM<br/>to summarize old turns"]
        BuildCompressed["Build compressed<br/>message list:<br/>summary + recent"]
    end
    
    subgraph Final["Final Request"]
        Inject["Inject compressed<br/>messages into turn loop"]
        Call["Call LLM with<br/>reduced tokens"]
    end
    
    Messages --> Budget
    Budget -->|Under limit| Call
    Budget -->|Over limit| Compress
    
    Compress --> Summarize
    Summarize --> BuildCompressed
    BuildCompressed --> Inject
    Inject --> Call
```

---

## Data Flow: Session Persistence

```mermaid
graph LR
    subgraph Turn["Conversation Turn"]
        Input["User input"]
        Model["LLM response"]
        Tools["Tool results"]
    end
    
    subgraph Build["Build Record"]
        Messages["Assemble<br/>all messages"]
        Metadata["Add metadata:<br/>timestamp, session_id"]
        Serialize["Serialize to JSON"]
    end
    
    subgraph Store["SQLite Storage"]
        Sessions["sessions table"]
        Messages_Table["messages table"]
        FTS["FTS5 search index<br/>(full-text)"]
    end
    
    subgraph Retrieve["Session Retrieval"]
        Load["Load session by ID"]
        Search["Search past turns"]
        Window["Extract context window"]
    end
    
    Input --> Messages
    Model --> Messages
    Tools --> Messages
    
    Messages --> Metadata
    Metadata --> Serialize
    
    Serialize -->|INSERT| Sessions
    Serialize -->|INSERT| Messages_Table
    Serialize -->|INDEX| FTS
    
    Sessions -.->|for skill learning| Retrieve
    Messages_Table -.->|for memory| Retrieve
    FTS -.->|quick search| Retrieve
```

---

## Cron Job Execution

```mermaid
sequenceDiagram
    participant User
    participant CLI as hermes cron
    participant Scheduler as scheduler.py
    participant Jobs as jobs.json
    participant Agent as AIAgent
    participant Platform as Platform Adapter
    
    User->>CLI: Create cron job<br/>(schedule + prompt)
    CLI->>Jobs: Write to jobs.json
    
    Scheduler->>Scheduler: Every 60s: tick()
    Scheduler->>Jobs: Load jobs
    Scheduler->>Scheduler: Evaluate croniter<br/>expressions
    
    loop For each due job
        Scheduler->>Agent: Run job prompt<br/>(as new session)
        Agent->>Agent: Full turn loop
        Agent-->>Scheduler: response
        
        Scheduler->>Platform: Deliver to<br/>configured platform
        Platform-->>User: Message sent
    end
```

---

## Frontend Architecture

### TUI (Terminal)
```
ui-tui/
├── src/entry.tsx              (Ink component tree)
├── spawns                      (gateway child process)
├── stdio JSON-RPC              (bidirectional messages)
└── streams output              (streaming tool results)
```

### Desktop (Electron)
```
apps/desktop/
├── React 19 + Vite             (UI layer)
├── WebSocket to gateway        (message protocol)
├── IPC preload                 (single-use WebSocket ticket)
└── nanostores state mgmt       (client-side)
```

### Web Dashboard
```
web/
├── React 19 + React Router 7   (UI layer)
├── WebSocket to gateway        (message protocol)
├── OAuth + session-token auth  (authentication)
├── Pages: Chat, Sessions,      (features)
│   Logs, Plugins, Skills
└── i18n (19 languages)         (localization)
```

---

## Deployment Topology

```mermaid
graph TB
    subgraph Local["Local Deployment"]
        Python["Python 3.11+<br/>uv-managed venv"]
        Config["~/.hermes/<br/>config.yaml + .env"]
        DB["SQLite state.db"]
        Gateway["Gateway process<br/>(spawned by CLI)"]
        Platforms["Platform adapters"]
        
        Python -.->|run| Gateway
        Config -.->|read| Gateway
        DB -.->|persist| Gateway
        Platforms -.->|deliver| Platforms
    end
    
    subgraph Docker["Docker Deployment"]
        Image["Multi-arch image<br/>(linux/amd64, arm64)"]
        S6["s6-overlay<br/>supervision"]
        Mount["Bind-mount config<br/>+ data volume"]
        
        Image -.->|runs| S6
        S6 -.->|supervises| Gateway
        Mount -.->|persists| DB
    end
    
    subgraph Cloud["Serverless (Modal/Daytona)"]
        Function["Python function<br/>on demand"]
        Workspace["Workspace with<br/>persistent disk"]
        
        Function -.->|hibernates when idle| Workspace
        Workspace -.->|DB persisted| Workspace
    end
    
    subgraph Cloud2["Cloud VPS"]
        VPS["Ubuntu/Debian VM<br/>on DigitalOcean, Linode, etc."]
        Systemd["systemd service"]
        
        VPS -.->|runs| Systemd
        Systemd -.->|supervises| Gateway
    end
```

---

## Error Classification & Retry Logic

```mermaid
graph TB
    subgraph Error["API Call Error"]
        Caught["Exception caught"]
    end
    
    subgraph Classify["error_classifier.py"]
        Classify_Temp["Transient?<br/>(timeout, connect)"]
        Classify_Auth["Auth failure?<br/>(invalid key)"]
        Classify_Rate["Rate limit?<br/>(429)"]
        Classify_Other["Other?<br/>(model overloaded)"]
    end
    
    subgraph Action["Action"]
        RetryTemp["Retry with<br/>exponential backoff<br/>(3 attempts)"]
        RetryAuth["Fail immediately<br/>(fix auth)"]
        RetryRate["Retry with<br/>longer backoff"]
        Fallback["Try fallback provider"]
    end
    
    subgraph Result["Outcome"]
        Success["Success"]
        FinalFail["Final failure<br/>(logged + reported)"]
    end
    
    Caught --> Classify_Temp
    Caught --> Classify_Auth
    Caught --> Classify_Rate
    Caught --> Classify_Other
    
    Classify_Temp --> RetryTemp
    Classify_Auth --> RetryAuth
    Classify_Rate --> RetryRate
    Classify_Other --> Fallback
    
    RetryTemp -->|success| Success
    RetryTemp -->|3 failures| FinalFail
    RetryAuth --> FinalFail
    RetryRate -->|success| Success
    Fallback -->|success| Success
    Fallback -->|all exhausted| FinalFail
```

---

## Security Boundaries

```mermaid
graph TB
    subgraph Untrusted["Untrusted Input"]
        UserInput["User messages"]
        PlatformMsg["Platform messages<br/>(Telegram, Discord, etc.)"]
        SkillHub["Hub-installed skills<br/>(from registry)"]
    end
    
    subgraph Validate["Validation Layer"]
        MessageCheck["Message parsing<br/>(UTF-8, length limit)"]
        SkillGuard["Skill security scan<br/>(tools/skills_guard.py)"]
        PromptGuard["Prompt injection<br/>detection (cron jobs)"]
    end
    
    subgraph Safe["Safe Execution"]
        Terminal["Terminal:<br/>shlex.quote() + approval"]
        FileOps["File ops:<br/>realpath() + deny list"]
        CodeExec["Code execution:<br/>subprocess + env stripping"]
    end
    
    subgraph Logged["Logged & Auditable"]
        Log["All actions logged<br/>with context"]
        Approval["Dangerous commands<br/>require approval"]
    end
    
    UserInput --> MessageCheck
    PlatformMsg --> MessageCheck
    SkillHub --> SkillGuard
    
    MessageCheck --> Validate
    SkillGuard --> Validate
    
    Validate --> PromptGuard
    PromptGuard --> Safe
    
    Safe --> Terminal
    Safe --> FileOps
    Safe --> CodeExec
    
    Terminal --> Logged
    FileOps --> Logged
    CodeExec --> Logged
    Approval -.->|gates| Logged
```

---

## References

- **Project Overview**: See `docs/project-overview-pdr.md`
- **Codebase Map**: See `docs/codebase-summary.md`
- **Code Standards**: See `docs/code-standards.md`
- **Contributing**: See `CONTRIBUTING.md` in repo root
