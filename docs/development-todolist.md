# OpenClaw E2E Setup - Development Todo List

## Pre-Flight Checks

- [ ] Implement web search for latest OpenClaw version
- [ ] Implement web search for OpenClaw security advisories 2026
- [ ] Implement web search for OpenClaw Mac Mini setup guide latest
- [ ] Add version comparison logic against installed/configured versions

## Step 0: Hardware Check

- [x] Create hardware validation prompt/checklist
- [x] Add warning for non-dedicated machines (documented in CLAUDE.md)
- [x] Document minimum requirements (M4 Mac Mini, 16GB RAM, macOS 15+)

## Step 1: Prerequisites (`scripts/prerequisites.sh`)

- [x] Install Node.js 20+ via Homebrew
- [x] Install jq for JSON processing
- [x] Install OpenClaw via npm
- [x] Add version verification (openclaw --version, node --version, jq --version)
- [x] Add CVE patch check (>= 2026.1.29 for CVE-2026-25253)

## Step 2: Dedicated User Account (`scripts/create-user.sh`)

- [x] Create standard (non-admin) `openclaw` macOS user
- [x] Set up dedicated home directory
- [x] Set up separate keychain
- [x] Handle existing user scenarios gracefully

## Step 3: Security Hardening (`scripts/harden.sh`)

- [x] Set file permissions (700 on ~/.openclaw, 600 on config files)
- [x] Enable macOS firewall
- [x] Copy secure base config from `config/openclaw.json`
- [x] Configure loopback-only network binding (gateway.bind = "loopback")
- [x] Configure DM pairing mode

## Configuration Files

- [x] Create `config/openclaw.json` with secure defaults:
  - [x] gateway.bind = "loopback"
  - [x] DM pairing mode enabled
  - [x] Telegram channel config structure
  - [x] Cron schedule structure for briefings
- [x] Create `config/ai.openclaw.gateway.plist` launchd config:
  - [x] Auto-start on boot
  - [x] Auto-restart on crash
  - [x] Run as openclaw user

## Step 4: API Keys (`scripts/setup-keys.sh`)

- [x] Create non-interactive mode for Claude Code (avoid `read` prompts)
- [x] Support environment variables: ANTHROPIC_API_KEY, TAVILY_API_KEY, TELEGRAM_BOT_TOKEN
- [x] Write .env file with proper permissions (600)
- [ ] Add online check for .env format changes

## Step 5: Telegram Setup (`scripts/setup-telegram.sh`)

- [x] Create non-interactive mode (avoid `read` prompts)
- [x] Configure DM policy: allowlist mode
- [x] Allow configuration via command-line arguments
- [x] Set allowFrom array with user Telegram ID

## Step 6: Daemon Installation (`scripts/install-daemon.sh`)

- [x] Copy launchd plist to ~/Library/LaunchAgents/
- [x] Load and start the daemon
- [x] Verify daemon is active via launchctl

## Step 7: Skills Installation (`scripts/install-skills.sh`)

- [x] Install clawsec-suite (security scanner) FIRST
- [x] Install tavily-search (AI web search)
- [x] Install gog (Google Workspace)
- [x] Install apple-reminders (native macOS)
- [x] Add security audit after installation: `openclaw security audit --deep`
- [x] Add optional skills prompt (shopify, supabase, n8n, alpaca-trading, x-twitter)

## Step 8: Verification (`scripts/verify.sh`)

- [x] Check OpenClaw version is latest and patched
- [x] Check daemon is running
- [x] Check config permissions (700/600)
- [x] Check network is loopback-only
- [x] Check DM policy is pairing or allowlist
- [x] Check no plaintext secrets in config files
- [x] Check all installed skills pass security audit
- [x] Provide fix instructions for each failure

## Step 10: Daily Briefing (`scripts/setup-briefing.sh`)

- [x] Create non-interactive mode (avoid `read` prompts)
- [x] Configure cron schedule via command-line arguments
- [x] Support custom briefing prompt
- [x] Handle config file locking/unlocking (chflags)

## Build System (`Makefile`)

- [x] Add `all` target (full setup)
- [x] Add individual step targets (prerequisites, create-user, harden, etc.)
- [x] Add `verify` target
- [x] Add `clean`/`uninstall` target
- [x] Add `update` target for maintenance

## Documentation

- [ ] Expand README.md with usage instructions
- [ ] Document all environment variables
- [ ] Document optional skills and their purposes
- [ ] Document troubleshooting steps
- [ ] Document maintenance schedule (monthly updates, weekly audits)
