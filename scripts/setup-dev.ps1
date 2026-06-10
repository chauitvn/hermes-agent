# ============================================================================
# Hermes Agent - Dev environment bootstrap (Windows / Claude Code)
# ============================================================================
# Idempotent setup for LOCAL DEVELOPMENT on this repo (not the end-user
# installer - that's scripts\install.ps1). Creates a uv venv, installs the
# Python package with dev+all extras, installs frontend deps via `npm ci`,
# ensures ripgrep, then verifies the environment.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\setup-dev.ps1
#   .\scripts\setup-dev.ps1 -SkipFrontends      # Python core only
#   .\scripts\setup-dev.ps1 -SkipDesktop        # skip the heavy Electron build check
#
# Safe to re-run: each step is guarded / delegates idempotency to uv & npm.
#
# NOTE: We deliberately do NOT set $ErrorActionPreference='Stop'. Under Windows
# PowerShell 5.1, Stop turns every stderr line from a native exe (winget, npm,
# uv) into a terminating error, which would abort this script mid-run. Instead
# we check $LASTEXITCODE after each critical native command.
# ============================================================================

param(
    [switch]$SkipFrontends,
    [switch]$SkipDesktop,
    [string]$Python = "3.12"
)

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$summary = [System.Collections.Generic.List[string]]::new()
function Note($msg) { $summary.Add($msg); Write-Host "  $msg" -ForegroundColor DarkGray }
function Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Have($name) { [bool](Get-Command $name -ErrorAction SilentlyContinue) }
function Die($msg)  { Write-Host "ERROR: $msg" -ForegroundColor Red; exit 1 }
# Run a native command; fail with a clear message if it exits non-zero.
function Need($label) { if ($LASTEXITCODE -ne 0) { Die "$label failed (exit $LASTEXITCODE)" } }

# --- Prerequisites ----------------------------------------------------------
Step "Checking prerequisites"
$missing = @()
foreach ($t in @("uv", "node", "npm", "git")) {
    if (Have $t) { Note "$t found" } else { $missing += $t }
}
if ($missing.Count) {
    Write-Host "Install uv: https://docs.astral.sh/uv/  |  Node 22+: https://nodejs.org/" -ForegroundColor Yellow
    Die "Missing required tools: $($missing -join ', ')"
}

# --- ripgrep ----------------------------------------------------------------
# `rg` may be installed but not yet on this session's PATH (winget updates the
# user PATH for NEW shells). Treat "already installed" as success either way.
Step "Ensuring ripgrep"
if (Have rg) {
    Note "ripgrep already present"
} elseif (Have winget) {
    winget install --id BurntSushi.ripgrep.MSVC -e --accept-source-agreements --accept-package-agreements 2>$null | Out-Null
    Note "ripgrep ensured via winget (open a new shell for PATH)"
} elseif (Have scoop) {
    scoop install ripgrep | Out-Null
    Note "ripgrep ensured via scoop"
} else {
    Note "ripgrep NOT installed - no winget/scoop. Get it: https://github.com/BurntSushi/ripgrep/releases"
}

# --- Python venv + deps -----------------------------------------------------
Step "Python environment (uv)"
$venvPy = ".venv\Scripts\python.exe"
if (Test-Path $venvPy) {
    Note ".venv already exists - reusing"
} else {
    uv venv --python $Python .venv; Need "uv venv"
    Note ".venv created (Python $Python)"
}
uv pip install -e ".[all]" --python $venvPy; Need "uv pip install .[all]"
Note "installed .[all]"
uv pip install -e ".[dev]" --python $venvPy; Need "uv pip install .[dev]"
Note "installed .[dev] (pytest/ruff/ty)"

# --- Frontends --------------------------------------------------------------
if (-not $SkipFrontends) {
    # `npm ci` (lockfile-faithful) - `npm install` hits an esbuild hoisting
    # bug on Windows. See CLAUDE.md > Windows gotchas.
    Step "Frontend dependencies (npm ci)"
    npm ci; Need "npm ci"
    Note "npm ci complete"

    Step "Building frontends"
    npm run build --workspace ui-tui; Need "ui-tui build"; Note "ui-tui build OK"
    npm run build --workspace web; Need "web build"; Note "web build OK"
    if (-not $SkipDesktop) {
        npm run build --workspace apps/desktop; Need "desktop build"; Note "desktop build OK"
    } else {
        Note "desktop build SKIPPED (-SkipDesktop)"
    }
} else {
    Note "frontends SKIPPED (-SkipFrontends)"
}

# --- Verify -----------------------------------------------------------------
Step "Verifying"
$env:PYTHONUTF8 = 1
& ".venv\Scripts\hermes.exe" --help | Out-Null
if ($LASTEXITCODE -ne 0) { Die "hermes --help failed (exit $LASTEXITCODE)" }
Note "hermes --help exit 0"
if (Have rg) { Note "rg $((rg --version | Select-Object -First 1))" }

# --- Summary ----------------------------------------------------------------
Write-Host "`n==> Dev environment ready" -ForegroundColor Green
$summary | ForEach-Object { Write-Host "  - $_" }
Write-Host "`nNext: run tests with" -ForegroundColor Cyan
Write-Host '  $env:PYTHONUTF8=1; .venv\Scripts\python.exe -m pytest -m "not integration" --timeout=30 --ignore=tests/tools/test_search_hidden_dirs.py'
