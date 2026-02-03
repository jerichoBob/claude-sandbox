# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Claude Sandbox is a Docker-based sandboxing utility for safely analyzing untrusted or suspicious code using Claude Code's `/risk-analysis` and `/should-i-trust-it` skills without compromising the host system.

## Build and Run Commands

```bash
# Build the Docker image
docker build -t claude-sandbox .

# Analyze a suspicious project (convenience script)
./analyze-untrusted /path/to/suspicious/project

# Manual docker run with all security flags
docker run -it --rm \
  -v /path/to/project:/project:ro \
  -e ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY \
  --network=none \
  --memory=2g \
  --cpus=1 \
  claude-sandbox
```

## Architecture

**Three-Tier Security Isolation:**
- **Level 1 (Low):** Separate Claude Code session - context isolation only
- **Level 2 (Medium):** Docker container - process, filesystem, network isolation (this repo implements this)
- **Level 3 (High):** Disposable VM via OrbStack/Lima/cloud - full hardware virtualization

**Docker Security Flags:**
- `-v /path:ro` - Read-only mount prevents host modification
- `--network=none` - Blocks network to prevent data exfiltration
- `--memory=2g` / `--cpus=1` - Resource limits against fork bombs and crypto mining
- Non-root "analyst" user in container

## Key Files

- `Dockerfile` - Container setup with Node 20-slim, Claude Code CLI, non-root user
- `analyze-untrusted` - Bash convenience wrapper for docker run
- `untrusted-code-analysis-guide.md` - Detailed guide on all three isolation options
