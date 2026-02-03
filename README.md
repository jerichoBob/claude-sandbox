# Claude Sandbox - Untrusted Code Analysis

## Purpose

This directory contains tooling for running Claude Code's `/risk-analysis` and `/should-i-trust-it` skills on untrusted projects **without polluting your main session context** or compromising your system.

## Current Status

**Next step:** Build the Docker image, then use it to analyze untrusted code.

---

## Quick Start

### 1. Build the Docker Image

```bash
docker build -t claude-sandbox .
```

### 2. Analyze Untrusted Code

```bash
# Replace /path/to/suspicious/project with actual path
docker run -it --rm \
  -v /path/to/suspicious/project:/project:ro \
  -e ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY \
  --network=none \
  --memory=2g \
  --cpus=1 \
  claude-sandbox
```

### 3. Inside the Container

```
/should-i-trust-it
# or
/risk-analysis
```

---

## Files to Create

### Dockerfile

```dockerfile
FROM node:20-slim

# Install Claude Code
RUN npm install -g @anthropic-ai/claude-code

# Create non-root user for security
RUN useradd -m -s /bin/bash analyst
USER analyst
WORKDIR /project

ENTRYPOINT ["claude"]
```

### analyze-untrusted (convenience script)

Save to `~/bin/analyze-untrusted` and `chmod +x`:

```bash
#!/bin/bash
set -e

PROJECT_PATH="${1:-.}"
ABSOLUTE_PATH=$(cd "$PROJECT_PATH" && pwd)

echo "============================================"
echo "Claude Sandbox - Untrusted Code Analysis"
echo "============================================"
echo "Target:    $ABSOLUTE_PATH"
echo "Mode:      Read-only mount, no network"
echo "============================================"
echo ""

docker run -it --rm \
  -v "$ABSOLUTE_PATH:/project:ro" \
  -e ANTHROPIC_API_KEY="$ANTHROPIC_API_KEY" \
  --network=none \
  --memory=2g \
  --cpus=1 \
  claude-sandbox
```

---

## Security Flags Explained

| Flag | Purpose |
|------|---------|
| `-v ...:/project:ro` | Mount project as **read-only** - can't modify host files |
| `--network=none` | **No network access** - prevents data exfiltration |
| `--memory=2g` | Limit memory - prevents fork bombs |
| `--cpus=1` | Limit CPU - prevents crypto mining |
| `--rm` | Auto-delete container when done |

---

## Three Isolation Levels

### Option 1: Separate Session (Low)
Just open a new terminal and run `claude` there. Context isolation only.

**Use for:** Popular open-source libraries, code from known sources

### Option 2: Docker Container (Medium) ← THIS SETUP
Process, filesystem, and network isolation.

**Use for:** Unknown GitHub repos, third-party code

### Option 3: Disposable VM (Maximum)
Full hardware virtualization with OrbStack, Lima, or cloud instance.

**Use for:** Suspected malware, APT-level threats

```bash
# OrbStack example
orb create ubuntu analysis-vm
orb push /path/to/suspicious analysis-vm:/home/default/project
orb shell analysis-vm
# ... install claude, analyze, then:
orb delete analysis-vm
```

---

## Pre-Analysis Security Checks

Before even running Claude on untrusted code:

```bash
# Check repo size (large = hiding binaries?)
du -sh /path/to/repo

# Find large files
find /path/to/repo -type f -size +10M

# Check for executables
find . -name "*.exe" -o -name "*.dll" -o -name "*.so"

# Check for eval/exec patterns
grep -r "eval(" . --include="*.js"
grep -r "exec(" . --include="*.py"

# Check for Claude hooks (could auto-execute!)
cat .claude/settings.json 2>/dev/null
ls -la .claude/hooks/ 2>/dev/null
```

---

## Why This Matters

Running analysis on untrusted code can:
1. **Pollute context** - Malicious patterns loaded into conversation
2. **Execute hooks** - Project's `.claude/hooks/` can run arbitrary code
3. **Trigger scripts** - `package.json` postinstall, Makefile targets, etc.
4. **Exfiltrate data** - If network access exists

The Docker approach prevents #2, #3, #4 and isolates #1 to a disposable session.

---

## Original Context

Bob wanted to analyze a new project using `/risk-analysis` or `/should-i-trust-it` without:
- Polluting his main Claude session context
- Risking his host system

This sandbox provides medium-level isolation via Docker. For higher-risk code, use a disposable VM (Option 3).
