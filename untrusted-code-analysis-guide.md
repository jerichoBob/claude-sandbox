# Analyzing Untrusted Code with Claude Code

A guide for running `/risk-analysis` or `/should-i-trust-it` on potentially malicious projects without polluting your current context or compromising your system.

---

## Why Isolation Matters

Running analysis tools on untrusted code can:
- Load malicious patterns into conversation context
- Execute hooks defined in the project's `.claude/` directory
- Trigger scripts referenced in `package.json`, `Makefile`, etc.
- Read files that contain exploit attempts or sensitive data references

---

## Option 1: Separate Claude Code Session (Low Isolation)

**Best for:** Projects from known sources, open-source repos you're evaluating

**Isolation level:** Context separation only

### Steps

```bash
# Open a NEW terminal window/tab
cd /path/to/suspicious/project

# Start fresh Claude Code session
claude

# Run analysis
/should-i-trust-it
# or
/risk-analysis
```

### Pros
- Simple, no setup required
- Full Claude Code functionality

### Cons
- Shares filesystem access with your main system
- Network access available
- Could execute malicious hooks/scripts

---

## Option 2: Docker Container (Medium Isolation)

**Best for:** Unknown GitHub repos, third-party code, anything you wouldn't run directly

**Isolation level:** Process, filesystem, and network isolation

### Prerequisites
- Docker installed (`brew install docker` or [Docker Desktop](https://www.docker.com/products/docker-desktop))

### Setup

Create this Dockerfile (save as `Dockerfile.claude-sandbox`):

```dockerfile
FROM node:20-slim

# Install Claude Code
RUN npm install -g @anthropic-ai/claude-code

# Create non-root user
RUN useradd -m -s /bin/bash analyst
USER analyst
WORKDIR /project

ENTRYPOINT ["claude"]
```

Build the image:

```bash
docker build -f Dockerfile.claude-sandbox -t claude-sandbox .
```

### Usage

```bash
# Run with read-only mount and no network
docker run -it --rm \
  -v /path/to/suspicious/project:/project:ro \
  -e ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY \
  --network=none \
  --memory=2g \
  --cpus=1 \
  claude-sandbox

# Inside container, run analysis
/should-i-trust-it
```

### Security Flags Explained

| Flag | Purpose |
|------|---------|
| `-v ...:/project:ro` | Mount project as **read-only** |
| `--network=none` | **No network access** - prevents exfiltration |
| `--memory=2g` | Limit memory (prevents fork bombs) |
| `--cpus=1` | Limit CPU (prevents crypto mining) |
| `--rm` | Auto-delete container when done |

### Pros
- Strong filesystem isolation
- Network disabled by default
- Resource limits prevent abuse
- Easy to set up and repeat

### Cons
- Requires Docker
- Some advanced attacks could still escape (container breakouts are rare but possible)
- Malicious code could still attempt to exploit Claude Code itself

### Convenience Script

Save as `~/bin/analyze-untrusted`:

```bash
#!/bin/bash
set -e

PROJECT_PATH="${1:-.}"
ABSOLUTE_PATH=$(cd "$PROJECT_PATH" && pwd)

echo "Analyzing: $ABSOLUTE_PATH"
echo "Mode: Read-only, no network"
echo ""

docker run -it --rm \
  -v "$ABSOLUTE_PATH:/project:ro" \
  -e ANTHROPIC_API_KEY="$ANTHROPIC_API_KEY" \
  --network=none \
  --memory=2g \
  --cpus=1 \
  claude-sandbox
```

Usage: `analyze-untrusted /path/to/sketchy/repo`

---

## Option 3: Disposable VM (Maximum Isolation)

**Best for:** Highly suspicious code, known malware samples, APT-level threats

**Isolation level:** Full hardware virtualization

### Option 3a: OrbStack (macOS - Recommended)

[OrbStack](https://orbstack.dev/) is fast and lightweight.

```bash
# Install
brew install orbstack

# Create disposable Linux VM
orb create ubuntu analysis-vm

# Enter VM
orb shell analysis-vm

# Inside VM: install Node.js and Claude Code
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs
npm install -g @anthropic-ai/claude-code

# Copy suspicious code INTO the VM (don't mount from host)
# Exit VM, then:
orb push /path/to/suspicious/project analysis-vm:/home/default/project

# Re-enter and analyze
orb shell analysis-vm
cd ~/project
export ANTHROPIC_API_KEY="your-key-here"
claude
/should-i-trust-it

# When done, destroy the VM completely
orb delete analysis-vm
```

### Option 3b: Lima (macOS - Open Source)

```bash
# Install
brew install lima

# Create VM
limactl create --name=analysis

# Start VM
limactl start analysis

# Shell into VM
limactl shell analysis

# Install dependencies and Claude Code (same as above)
# ...

# Destroy when done
limactl delete analysis
```

### Option 3c: Cloud Instance (Any Platform)

For maximum isolation, use a cloud VM:

```bash
# AWS (cheapest spot instance)
aws ec2 run-instances \
  --image-id ami-0c55b159cbfafe1f0 \
  --instance-type t3.micro \
  --instance-market-options '{"MarketType":"spot"}' \
  --key-name your-key

# SSH in, install Claude Code, analyze, then terminate
aws ec2 terminate-instances --instance-ids i-xxxxx
```

### Pros
- Complete isolation from host system
- Cannot escape to host filesystem
- Disposable - delete after use
- Can disconnect network entirely

### Cons
- More setup overhead
- Slower to start/stop
- May incur cloud costs

---

## Quick Reference: Which Option to Use

| Scenario | Recommended Option |
|----------|-------------------|
| Popular open-source library | Option 1 (Separate Session) |
| Random GitHub repo | Option 2 (Docker) |
| Code from unknown source | Option 2 (Docker) |
| Suspected malicious code | Option 3 (VM) |
| Known malware sample | Option 3 (Cloud VM) |
| Client code under NDA | Option 2 or 3 (for confidentiality) |

---

## Additional Security Tips

### Before Analysis

1. **Check the repo size** - Massive repos might be hiding binaries
   ```bash
   du -sh /path/to/repo
   find /path/to/repo -type f -size +10M
   ```

2. **Look for obvious red flags**
   ```bash
   # Check for suspicious file types
   find . -name "*.exe" -o -name "*.dll" -o -name "*.so"

   # Check for encoded/obfuscated content
   grep -r "eval(" . --include="*.js"
   grep -r "exec(" . --include="*.py"
   ```

3. **Review hooks before running Claude Code**
   ```bash
   cat .claude/settings.json 2>/dev/null
   ls -la .claude/hooks/ 2>/dev/null
   ```

### During Analysis

- Don't run `npm install`, `pip install`, or any package manager
- Don't execute any scripts the code suggests
- Don't follow URLs in the code without inspection

### After Analysis

- If using Docker: Container auto-deletes with `--rm`
- If using VM: Delete the VM entirely
- If suspicious: Don't copy any files back to your host

---

## See Also

- `/should-i-trust-it` - Verify skill files for malicious patterns
- `/risk-analysis` - Deal qualification and risk assessment
- [Docker Security Best Practices](https://docs.docker.com/engine/security/)
- [OWASP Code Review Guide](https://owasp.org/www-project-code-review-guide/)
