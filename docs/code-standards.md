# Hermes Agent — Code Standards & Architecture

## File & Directory Naming

### Python Files
- **Naming**: kebab-case with descriptive purpose
- **Examples**: `context_compressor.py`, `web_tools.py`, `skill_utils.py`, `gateway_windows.py`
- **Rationale**: Self-documenting for LLM tools (Grep, Glob); grep `context_compressor` finds exactly one module

### TypeScript/JavaScript Files
- **Naming**: kebab-case for utilities/components
- **Examples**: `chat-input.tsx`, `message-list.tsx`, `gateway-client.ts`
- **Avoid**: PascalCase for filenames (reserve for React component classes only if absolutely necessary)

### Test Files
- **Naming**: `test_<module>.py` or `<module>.test.ts`
- **Location**: `tests/` mirrors source structure (e.g., `tools/web_tools.py` → `tests/test_tools/test_web_tools.py`)
- **Size**: Individual test files <200 LOC; split if larger

### Directories
- **Naming**: kebab-case for public APIs (e.g., `skill_tools/`, `memory_provider/`)
- **Organization**: Logical grouping by domain, not by type (e.g., `tools/` not `handlers/`, `services/`)

---

## Python Code Style

### PEP 8 with Pragmatism

```python
# ✅ Good: Clear intent, follows PEP 8
def process_message(msg: str, max_len: int = 500) -> str:
    """Process incoming message and truncate if needed."""
    return msg[:max_len].strip()

# ❌ Bad: Line too long, unclear abbreviation
def process_message(msg: str, max_len: int = 500) -> str: return msg[:max_len].strip()

# ⚠️  Acceptable (pragmatic): Line length is not strictly enforced
# As long as it's readable and not >120 chars, it's fine.
def call_api_with_retry(
    url: str, payload: dict, max_retries: int = 3, timeout: float = 10.0
) -> dict:
    """Make HTTP call with exponential backoff."""
    ...
```

### Docstrings

```python
# Module-level docstring
"""Gateway session management — route messages, manage context, reset policies."""

# Function docstring: one-liner if simple; multi-line if complex
def search_sessions(query: str, limit: int = 10) -> list[Session]:
    """Search past sessions by keyword; return top N matches."""
    ...

# Complex function: describe args, return, raises
def sync_memory(turn: Turn, provider: MemoryProvider) -> None:
    """
    Persist turn to memory backend.
    
    Args:
        turn: Completed conversation turn (messages + tools + result)
        provider: Memory backend (honcho, mem0, etc.)
    
    Raises:
        MemoryProviderError: If sync fails (will be caught and logged)
    """
    ...
```

### Comments

```python
# ✅ Good: Explain WHY, not WHAT
if platform.system() == "Windows":
    # Windows os.kill(pid, 0) is NOT a no-op — it broadcasts CTRL_C to the entire
    # console process group. Use psutil for cross-platform liveness checks.
    return psutil.pid_exists(pid)

# ❌ Bad: Narrates what the code does
x = 5  # Set x to 5
result = x * 2  # Multiply x by 2

# ✅ Good: Complex logic gets a comment block
# Compress old turns by keeping N recent + 1 summarized block of older ones.
# This avoids token explosion while preserving recent context fidelity.
recent_turns = messages[-self.keep_recent_turns :]
older_turns = messages[: -self.keep_recent_turns]
if older_turns:
    summary = compress_turns(older_turns)
    messages = [summary] + recent_turns
```

### Type Hints

```python
# ✅ Always use type hints on function signatures
from typing import Optional, Union

def handle_message(text: str, metadata: Optional[dict[str, str]] = None) -> None:
    """Process message with optional metadata."""
    ...

# ✅ Use modern union syntax (Python 3.10+)
def get_value(key: str, default: str | None = None) -> str | None:
    """Get config value or return default."""
    ...

# ✅ Annotate class attributes
class Agent:
    model: str
    context_limit: int
    tools: dict[str, Callable]
    
    def __init__(self, model: str, context_limit: int):
        self.model = model
        self.context_limit = context_limit
        self.tools = {}
```

### Error Handling

```python
# ✅ Good: Catch specific exceptions, log with context
try:
    response = await api_call(url)
except httpx.ConnectError as e:
    logger.warning(f"API unreachable ({url}), retrying", exc_info=True)
    return await retry_with_backoff(api_call, url)
except httpx.TimeoutError:
    logger.error("API timeout after 10s", exc_info=True)
    raise

# ❌ Bad: Bare except, swallow errors, no logging
try:
    response = await api_call(url)
except:
    pass

# ✅ Good: Use context managers for cleanup
with open(path, encoding="utf-8") as f:
    data = f.read()

# ✅ Good: Specific error for context
def load_config(path: str) -> dict:
    """Load YAML config; raise if invalid."""
    try:
        with open(path, encoding="utf-8-sig") as f:
            return yaml.safe_load(f)
    except FileNotFoundError:
        raise ConfigError(f"Config not found: {path}")
    except yaml.YAMLError as e:
        raise ConfigError(f"Invalid YAML in {path}: {e}")
```

### Logging

```python
# ✅ Good: Use named logger, appropriate level, include context
import logging
logger = logging.getLogger(__name__)

def start_gateway():
    logger.info("Starting gateway with 8 platform adapters")
    try:
        gateway = GatewayRunner(config)
        gateway.start()
    except Exception as e:
        logger.error(f"Gateway failed to start: {e}", exc_info=True)
        raise

# ✅ Include structured context in logs
logger.info(
    "Message delivered",
    extra={
        "platform": "telegram",
        "user_id": user_id,
        "turn_count": len(messages),
    },
)
```

---

## Architecture Patterns

### Self-Registering Tools

```python
"""my_tool — Brief description."""

import json
from tools.registry import registry

def my_tool(param1: str, param2: int = 10) -> str:
    """Handler — returns JSON string."""
    result = do_work(param1, param2)
    return json.dumps(result)

MY_TOOL_SCHEMA = {
    "type": "function",
    "function": {
        "name": "my_tool",
        "description": "What this tool does.",
        "parameters": {
            "type": "object",
            "properties": {
                "param1": {"type": "string", "description": "..."},
                "param2": {"type": "integer", "default": 10},
            },
            "required": ["param1"],
        },
    },
}

def _check_requirements() -> bool:
    """Return True if dependencies available."""
    try:
        import some_package  # noqa: F401
        return True
    except ImportError:
        return False

registry.register(
    name="my_tool",
    toolset="my_toolset",
    schema=MY_TOOL_SCHEMA,
    handler=lambda args, **kw: my_tool(**args, **kw),
    check_fn=_check_requirements,
)
```

### Abstract Base Classes for Extension

```python
from abc import ABC, abstractmethod

class MemoryProvider(ABC):
    """ABC for pluggable memory backends."""
    
    @abstractmethod
    def sync_turn(self, turn: Turn) -> None:
        """Persist turn to backend."""
        ...
    
    @abstractmethod
    def prefetch(self, session_id: str) -> Memory:
        """Load relevant memories for session."""
        ...

class HonchoMemory(MemoryProvider):
    """Honcho backend implementation."""
    
    def sync_turn(self, turn: Turn) -> None:
        self.client.add_messages(...)
    
    def prefetch(self, session_id: str) -> Memory:
        return self.client.get_memories(...)
```

### Platform Adapters

```python
from gateway.platforms.base import BasePlatformAdapter

class TelegramAdapter(BasePlatformAdapter):
    """Telegram platform integration."""
    
    def __init__(self, config: dict):
        super().__init__(config)
        self.bot = telegram.Bot(config["api_key"])
    
    async def send_message(self, chat_id: str, text: str) -> None:
        """Send message to Telegram chat."""
        await self.bot.send_message(chat_id, text)
    
    async def listen(self) -> AsyncIterator[Message]:
        """Listen for incoming messages."""
        async for update in self.bot.listen():
            yield self._parse_update(update)
```

### Configuration Validation

```python
from pydantic import BaseModel, Field

class AgentConfig(BaseModel):
    """Agent configuration with validation."""
    model: str = Field(..., description="LLM model ID")
    context_limit: int = Field(default=4096, ge=1024, le=200000)
    temperature: float = Field(default=0.7, ge=0.0, le=2.0)
    
    class Config:
        extra = "forbid"  # Reject unknown fields

# Load and validate
config_dict = yaml.safe_load(open("config.yaml"))
config = AgentConfig(**config_dict)  # Raises ValidationError if invalid
```

---

## Cross-Platform Compatibility

### Absolute Rules

1. **Never use `os.kill(pid, 0)` for liveness checks** — it kills the process on Windows.
   ```python
   # ✅ Good: Cross-platform
   import psutil
   if psutil.pid_exists(pid):
       # Process is alive
       ...
   ```

2. **Use `pathlib.Path` for file paths** — never string concatenation with `/`.
   ```python
   # ✅ Good
   from pathlib import Path
   config_path = Path.home() / ".hermes" / "config.yaml"
   
   # ❌ Bad: Breaks on Windows
   config_path = os.path.expanduser("~/.hermes/config.yaml")
   ```

3. **Resolve symlinks before access control checks**.
   ```python
   # ✅ Good: Prevents symlink bypass
   real_path = path.resolve()
   if real_path.parent in PROTECTED_DIRS:
       raise PermissionError(f"Cannot write to {real_path}")
   ```

4. **Use `shutil.which()` before shelling out**.
   ```python
   # ✅ Good: Finds .cmd/.bat on Windows, checks PATH
   git_exe = shutil.which("git")
   if not git_exe:
       raise ToolNotFoundError("git not installed")
   result = subprocess.run([git_exe, "status"])
   ```

5. **Catch `ImportError` + `NotImplementedError` for Unix-only modules**.
   ```python
   # ✅ Good: Graceful fallback
   try:
       from fcntl import flock
   except (ImportError, NotImplementedError):
       # Unix-only; skip file locking on Windows
       flock = lambda fd, op: None
   ```

6. **Use `encoding="utf-8-sig"` for files that may have UTF-8 BOM**.
   ```python
   # ✅ Good: Handles Notepad-saved files on Windows
   with open(config_path, encoding="utf-8-sig") as f:
       config = yaml.safe_load(f)
   ```

7. **Gate process management with `sys.platform` checks**.
   ```python
   # ✅ Good: Different backends for different OSes
   if sys.platform == "win32":
       kwargs["creationflags"] = subprocess.CREATE_NEW_PROCESS_GROUP
   else:
       kwargs["preexec_fn"] = os.setsid
   ```

---

## Testing Standards

### Test Organization

```
tests/
├── conftest.py              # Shared fixtures, markers, timeout
├── test_tools/
│   ├── test_terminal_tool.py
│   ├── test_web_tools.py
│   └── ...
├── test_agent/
│   ├── test_prompt_builder.py
│   └── ...
└── test_skills/
    ├── test_skill_loading.py
    └── ...
```

### Test Fixtures

```python
# tests/conftest.py
import pytest

@pytest.fixture
def hermes_config(tmp_path):
    """Temporary Hermes config directory."""
    config_dir = tmp_path / ".hermes"
    config_dir.mkdir()
    (config_dir / "config.yaml").write_text("model: openrouter/gpt-4")
    return config_dir

@pytest.fixture
def mock_agent(hermes_config, monkeypatch):
    """Agent with mocked API client."""
    monkeypatch.setenv("HERMES_HOME", str(hermes_config))
    agent = AIAgent(config_path=str(hermes_config / "config.yaml"))
    return agent
```

### Test Markers

```python
# Mark integration tests (skipped by default in CI)
@pytest.mark.integration
def test_call_real_api():
    """Test against live Telegram bot."""
    ...

# Mark platform-specific tests
@pytest.mark.skipif(sys.platform != "win32", reason="Windows-only regression")
def test_windows_process_group():
    """Verify Windows process group creation."""
    ...

# Mark slow tests
@pytest.mark.slow
def test_large_file_search(large_corpus):
    """Search through 1GB of files."""
    ...
```

### Mocking & Fixtures

```python
# ✅ Good: Mock external dependencies
def test_send_message_to_telegram(monkeypatch):
    """Verify message format without calling Telegram API."""
    calls = []
    
    def mock_api_call(endpoint, **kwargs):
        calls.append((endpoint, kwargs))
        return {"ok": True}
    
    monkeypatch.setattr("telegram_adapter.api_call", mock_api_call)
    
    adapter = TelegramAdapter(config)
    adapter.send_message("12345", "Hello")
    
    assert calls == [("sendMessage", {"chat_id": "12345", "text": "Hello"})]
```

---

## Security Standards

### Shell Injection Prevention

```python
# ✅ Good: Use shlex.quote() for user input
import shlex
user_cmd = input("Enter command: ")
safe_cmd = f"echo {shlex.quote(user_cmd)}"
os.system(safe_cmd)

# ❌ Bad: User input in shell string
user_cmd = input("Enter command: ")
os.system(f"echo {user_cmd}")  # Injection vulnerability
```

### Secret Management

```python
# ✅ Good: Load from env, never log
api_key = os.getenv("OPENAI_API_KEY")
if not api_key:
    raise ConfigError("OPENAI_API_KEY not set")

# ✅ Good: Strip secrets from logs
def log_api_call(url, headers):
    safe_headers = {k: "***" if "auth" in k.lower() else v for k, v in headers.items()}
    logger.info(f"API call to {url}", extra={"headers": safe_headers})

# ❌ Bad: Logging API key
logger.info(f"API call with key {api_key}")
```

### Access Control

```python
# ✅ Good: Resolve symlinks, check real path
path = Path(user_input).resolve()
protected = [Path.home() / ".ssh", Path("/etc/shadow")]
if any(path == p or path.is_relative_to(p) for p in protected):
    raise PermissionError(f"Cannot write to {path}")

# ✅ Good: Dangerous command approval
if is_dangerous_command(cmd):
    response = approve_command(cmd)  # Interactive approval
    if not response:
        raise PermissionError(f"Command blocked by approval: {cmd}")
```

---

## Performance Guidelines

### Async/Await

```python
# ✅ Good: Use async for I/O-bound operations
async def fetch_multiple_urls(urls: list[str]) -> list[str]:
    """Fetch URLs concurrently."""
    async with httpx.AsyncClient() as client:
        tasks = [client.get(url) for url in urls]
        responses = await asyncio.gather(*tasks)
        return [r.text for r in responses]

# ✅ Good: Use ThreadPoolExecutor for blocking I/O
def sync_blocking_operation():
    """Run blocking operation in thread pool."""
    loop = asyncio.get_event_loop()
    return await loop.run_in_executor(None, blocking_func)
```

### Caching & Memoization

```python
# ✅ Good: Cache expensive computations
from functools import lru_cache

@lru_cache(maxsize=128)
def get_model_metadata(model: str) -> ModelMetadata:
    """Get model context, pricing (cached)."""
    return fetch_from_openrouter(model)

# ✅ Good: Lazy loading
def get_skill_list():
    """Load skills on first call, cache thereafter."""
    if not hasattr(get_skill_list, "_cache"):
        get_skill_list._cache = discover_skills()
    return get_skill_list._cache
```

---

## Dependency Management

### Pinning Policy

```toml
# pyproject.toml

[project]
dependencies = [
    # Exact pins for core (supply chain security)
    "openai==2.24.0",
    "pydantic==2.13.4",
    
    # Upper bound for transitives (prevent breaking changes)
    "urllib3>=2.7.0,<3",
]

[project.optional-dependencies]
# Exact pins for optional (lazy-load paths)
anthropic = ["anthropic==0.87.0"]
# Pre-1.0 packages: tight window
asyncpg = ["asyncpg>=0.29,<0.32"]
```

### Version Compatibility

```python
# ✅ Good: Handle version ranges gracefully
try:
    from pydantic.v1 import BaseModel  # pydantic 2.x
except ImportError:
    from pydantic import BaseModel  # pydantic 1.x
```

---

## Documentation Conventions

### Inline Comments (Sparse)

```python
# ✅ Good: Only when non-obvious
# Honcho uses advisory locks to serialize concurrent profile updates.
# We check for the lock in a loop to avoid deadlock on slow disks.
for attempt in range(5):
    if acquire_lock("profile.lock"):
        break
    time.sleep(0.1)
```

### Module Docstrings

```python
"""gateway_windows — Windows-specific gateway process management.

Exports:
  spawn_detached: Spawn pythonw.exe with isolation flags
  
Notes:
  On Windows, python.exe is vulnerable to CTRL_C broadcasts from sibling
  processes. We use pythonw.exe + CREATE_BREAKAWAY_FROM_JOB to run the
  gateway as a true background process.
"""
```

---

## Code Review Checklist

- [ ] Cross-platform: No hardcoded `/`, `/tmp`, `/proc`, POSIX syscalls
- [ ] Security: No shell injection, secrets logged, symlinks resolved
- [ ] Error handling: Specific exceptions caught, logged with context
- [ ] Type hints: All function signatures annotated
- [ ] Tests: New code has >75% coverage; mocks external dependencies
- [ ] Dependencies: New deps have `<next_major` upper bounds
- [ ] Docs: docstrings explain non-obvious behavior; comments explain WHY
- [ ] Size: No file >200 LOC without good reason (split if larger)
- [ ] Naming: Files and vars are self-documenting (kebab-case for Python)
- [ ] Performance: No O(n²) loops, caching for expensive ops, async for I/O

---

## References

- **CONTRIBUTING.md**: Full contributing guide, skill authoring, PR process
- **Project Overview**: See `docs/project-overview-pdr.md`
- **Codebase Map**: See `docs/codebase-summary.md`
