# OpenClaw E2E Setup

Secure, scripted OpenClaw setup for Mac.

---

## What This Does (That `openclaw onboard` Doesn't)

| | `openclaw onboard` | This repo |
|---|---|---|
| Dedicated non-admin user | No | Yes |
| Loopback-only networking | No | Yes |
| DM allowlist | No | Yes |
| File permission lockdown | No | Yes (700/600) |
| Config immutability | No | Yes (`chflags uchg`) |
| Security scanner skill | No | Yes (installed first) |
| 15-point verification | No | Yes |
| Auto-checks for latest versions | No | Yes (via Claude Code) |

Plus:
- Token-based gateway authentication
- launchd daemon with auto-start and crash recovery
- 4 verified skills pre-installed
- Bonjour/mDNS disabled, secrets redacted from logs

## Requirements

| Requirement | Details |
|-------------|---------|
| Hardware | Mac Mini M4 (or any always-on Mac with Apple Silicon) |
| RAM | 16GB minimum |
| macOS | 15+ (Sequoia or later) |
| Access | Admin privileges |
| API Key | One LLM key (Anthropic, OpenAI, or Google) |
| Telegram | Account for bot communication (optional) |
| Discord | Account for bot communication (optional) |

## Quick Start

### Option 1: With Claude Code (Recommended)

```
Open Claude Code in this directory and say:

"Set up OpenClaw on this machine using the CLAUDE.md guide"
```

Claude reads CLAUDE.md, runs each script in order, asks for your API keys, and verifies the setup. Takes about 10 minutes.

### Option 2: Using Makefile

```bash
# Full installation
make all

# Configure API keys (required)
make setup-keys ANTHROPIC_KEY=sk-ant-xxx TAVILY_KEY=tvly-xxx TELEGRAM_TOKEN=123456:ABC

# Configure Telegram (optional)
make setup-telegram TELEGRAM_USER_ID=123456789

# Configure Discord (optional)
make setup-discord DISCORD_TOKEN=MTk4Nj... DISCORD_CLIENT_ID=123456...

# Optional: Set up daily briefing
make setup-briefing BRIEFING_TIME=07:00

# Check status
make status
```

### Option 3: Manual Step-by-Step

```bash
# 1. Install prerequisites (Node.js, jq, OpenClaw)
bash scripts/prerequisites.sh

# 2. Create dedicated user (requires sudo)
sudo bash scripts/create-user.sh

# 3. Security hardening + base config
sudo -u openclaw -i bash $(pwd)/scripts/harden.sh

# 4. Configure API keys (non-interactive)
bash scripts/setup-keys.sh --anthropic "sk-ant-xxx" --tavily "tvly-xxx" --telegram "123456:ABC"

# 5. Set up Telegram with allowlist
bash scripts/setup-telegram.sh --user-id 123456789 --enable --allowlist

# 6. Set up Discord (optional)
bash scripts/setup-discord.sh --bot-token "MTk4Nj..." --client-id "123456..." --enable

# 7. Install daemon (auto-start on boot)
sudo -u openclaw -i bash $(pwd)/scripts/install-daemon.sh

# 8. Install verified skills
sudo -u openclaw -i bash $(pwd)/scripts/install-skills.sh

# 9. Verify everything
sudo -u openclaw -i bash $(pwd)/scripts/verify.sh

# 10. Optional: daily briefing at 7am weekdays
bash scripts/setup-briefing.sh --time 07:00 --days weekdays
```

## Makefile Commands

| Command | Description |
|---------|-------------|
| `make all` | Full installation (default) |
| `make prerequisites` | Install Node.js, jq, OpenClaw |
| `make create-user` | Create openclaw user account |
| `make harden` | Apply security hardening |
| `make setup-keys` | Configure API keys |
| `make setup-telegram` | Configure Telegram integration |
| `make setup-discord` | Configure Discord integration |
| `make install-daemon` | Install and start daemon |
| `make install-skills` | Install recommended skills |
| `make verify` | Verify installation |
| `make setup-briefing` | Configure daily briefing |
| `make status` | Check daemon status |
| `make logs` | View OpenClaw logs |
| `make logs-error` | View error logs |
| `make stop` | Stop the daemon |
| `make restart` | Restart the daemon |
| `make audit` | Run security audit |
| `make update` | Update OpenClaw and skills |
| `make fix` | Fix verification issues |
| `make clean` | Remove configuration |
| `make uninstall` | Full uninstall including user |

## Security Posture

| Layer | Setting |
|-------|---------|
| User | Dedicated non-admin `openclaw` account |
| Network | Loopback only (127.0.0.1) |
| Auth | Token-based gateway |
| DMs | Allowlist (Telegram) or guild-restricted (Discord) |
| Sessions | Per-channel-peer isolation |
| Filesystem | Workspace-only access |
| Exec | Deny by default |
| Config | Immutable (`chflags uchg`) |
| Discovery | mDNS/Bonjour disabled |
| Logging | API keys auto-redacted |
| Daemon | Auto-start, auto-restart, crash recovery |

## File Structure

```
openclaw-setup/
├── CLAUDE.md                      # Instructions for Claude Code
├── README.md                      # This file
├── Makefile                       # Build automation
├── config/
│   ├── openclaw.json              # Secure base config
│   └── ai.openclaw.gateway.plist  # launchd daemon template
└── scripts/
    ├── prerequisites.sh           # Install Node.js + OpenClaw
    ├── create-user.sh             # Create dedicated macOS user
    ├── harden.sh                  # Security hardening + config
    ├── setup-keys.sh              # API key configuration (non-interactive)
    ├── setup-telegram.sh          # Telegram bot + allowlist (non-interactive)
    ├── setup-discord.sh           # Discord bot configuration (non-interactive)
    ├── install-daemon.sh          # launchd daemon setup
    ├── install-skills.sh          # Install verified skills
    ├── setup-briefing.sh          # Daily briefing (non-interactive)
    └── verify.sh                  # Post-setup verification
```

## Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| `ANTHROPIC_API_KEY` | Yes* | Anthropic API key (sk-ant-...) |
| `OPENAI_API_KEY` | Yes* | OpenAI API key (sk-...) |
| `GOOGLE_API_KEY` | Yes* | Google API key (AIza...) |
| `TAVILY_API_KEY` | Yes | Tavily API key for web search (tvly-...) |
| `TELEGRAM_BOT_TOKEN` | No | Telegram bot token from @BotFather |
| `TELEGRAM_USER_ID` | No | Your Telegram numeric ID from @userinfobot |
| `DISCORD_BOT_TOKEN` | No | Discord bot token from Developer Portal |
| `DISCORD_CLIENT_ID` | No | Discord application client ID |

*At least one LLM API key is required.

## Pre-installed Skills

| Skill | Description |
|-------|-------------|
| `clawsec-suite` | Security scanner (installed first) |
| `tavily-search` | AI-optimized web search |
| `gog` | Google Workspace (Gmail, Calendar, Drive) |
| `apple-reminders` | Native macOS reminders |

## Optional Skills

```bash
# Inspect before installing
npx clawhub inspect <skill-name>

# Install additional skills
npx clawhub install shopify          # E-commerce monitoring
npx clawhub install supabase         # Database queries
npx clawhub install n8n              # Workflow automation
npx clawhub install alpaca-trading   # Stock trading (paper mode!)
npx clawhub install x-twitter        # Social monitoring
```

Always run `openclaw security audit --deep` after installing new skills.

## Maintenance

| Task | Frequency | Command |
|------|-----------|---------|
| Update OpenClaw | Monthly | `make update` |
| Security audit | Weekly | `make audit` |
| Check logs | As needed | `make logs` |
| Check CVEs | Monthly | Search "OpenClaw CVE 2026" |

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Daemon not running | `make restart` |
| Permission errors | Verify running as correct user: `sudo -u openclaw -i` |
| API key errors | Check `.env` file: `cat ~/.openclaw/.env` |
| Telegram not responding | Verify bot token and user ID in config |
| Discord not responding | Verify bot token, client ID, and bot invite |
| Skills failing | Run `make audit` to check for issues |

```bash
# View error logs
make logs-error

# Run diagnostics
sudo -u openclaw -i openclaw doctor

# Fix common issues
make fix
```

## Why Mac Mini

| Factor | Why |
|--------|-----|
| Always-on | Runs as a daemon — boots, runs, restarts automatically |
| Power | ~5W idle, ~$1/month electricity |
| Silent | Fanless at agent workloads |
| Isolation | Separate machine, separate account, separate keychain |
| Price | M4 16GB is $500 |

## Known Issues

- **CVE-2026-25253** (patched in 2026.1.29): One-click RCE via WebSocket hijacking. The install script checks for this.
- **ClawHub malware** (Feb 2026): 1,184 malicious skills were purged. Only install verified skills. The security scanner checks for this.
- **macOS permissions**: After granting Full Disk Access / Accessibility, you must restart Terminal. The setup reminds you.

## License

MIT
