#!/bin/bash
# setup-keys.sh - Configure API keys for OpenClaw (non-interactive)
# Usage: bash scripts/setup-keys.sh --anthropic KEY --tavily KEY [--telegram TOKEN]
# Note: This script is designed to be non-interactive for Claude Code compatibility

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --anthropic KEY    Anthropic API key (sk-ant-...)"
    echo "  --openai KEY       OpenAI API key (sk-...)"
    echo "  --google KEY       Google API key (AIza...)"
    echo "  --tavily KEY       Tavily API key (tvly-...)"
    echo "  --telegram TOKEN   Telegram bot token"
    echo "  --discord TOKEN    Discord bot token"
    echo "  --user USER        Target user (default: openclaw)"
    echo "  --help             Show this help message"
    echo ""
    echo "Example:"
    echo "  $0 --anthropic sk-ant-xxx --tavily tvly-xxx --telegram 123456:ABC --discord MTk4NjIy..."
    exit 0
}

# Default values
TARGET_USER="openclaw"
ANTHROPIC_KEY=""
OPENAI_KEY=""
GOOGLE_KEY=""
TAVILY_KEY=""
TELEGRAM_TOKEN=""
DISCORD_TOKEN=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --anthropic)
            ANTHROPIC_KEY="$2"
            shift 2
            ;;
        --openai)
            OPENAI_KEY="$2"
            shift 2
            ;;
        --google)
            GOOGLE_KEY="$2"
            shift 2
            ;;
        --tavily)
            TAVILY_KEY="$2"
            shift 2
            ;;
        --telegram)
            TELEGRAM_TOKEN="$2"
            shift 2
            ;;
        --discord)
            DISCORD_TOKEN="$2"
            shift 2
            ;;
        --user)
            TARGET_USER="$2"
            shift 2
            ;;
        --help)
            usage
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            ;;
    esac
done

# Validate at least one LLM key is provided
if [[ -z "$ANTHROPIC_KEY" && -z "$OPENAI_KEY" && -z "$GOOGLE_KEY" ]]; then
    log_error "At least one LLM API key is required (--anthropic, --openai, or --google)."
    exit 1
fi

# Determine target directory
if [[ "$TARGET_USER" == "$(whoami)" ]]; then
    OPENCLAW_DIR="$HOME/.openclaw"
else
    OPENCLAW_DIR="/Users/$TARGET_USER/.openclaw"
fi

ENV_FILE="$OPENCLAW_DIR/.env"

log_info "Configuring API keys for user: $TARGET_USER"
log_info "Target directory: $OPENCLAW_DIR"

# Create directory if it doesn't exist
if [[ ! -d "$OPENCLAW_DIR" ]]; then
    log_info "Creating OpenClaw directory..."
    mkdir -p "$OPENCLAW_DIR"
fi

# Build .env content
ENV_CONTENT=""

if [[ -n "$ANTHROPIC_KEY" ]]; then
    ENV_CONTENT+="ANTHROPIC_API_KEY=$ANTHROPIC_KEY"$'\n'
    log_info "Added Anthropic API key."
fi

if [[ -n "$OPENAI_KEY" ]]; then
    ENV_CONTENT+="OPENAI_API_KEY=$OPENAI_KEY"$'\n'
    log_info "Added OpenAI API key."
fi

if [[ -n "$GOOGLE_KEY" ]]; then
    ENV_CONTENT+="GOOGLE_API_KEY=$GOOGLE_KEY"$'\n'
    log_info "Added Google API key."
fi

if [[ -n "$TAVILY_KEY" ]]; then
    ENV_CONTENT+="TAVILY_API_KEY=$TAVILY_KEY"$'\n'
    log_info "Added Tavily API key."
fi

if [[ -n "$TELEGRAM_TOKEN" ]]; then
    ENV_CONTENT+="TELEGRAM_BOT_TOKEN=$TELEGRAM_TOKEN"$'\n'
    log_info "Added Telegram bot token."
fi

if [[ -n "$DISCORD_TOKEN" ]]; then
    ENV_CONTENT+="DISCORD_BOT_TOKEN=$DISCORD_TOKEN"$'\n'
    log_info "Added Discord bot token."
fi

# Write .env file
log_info "Writing .env file..."
echo -n "$ENV_CONTENT" > "$ENV_FILE"

# Set permissions
if [[ "$TARGET_USER" != "$(whoami)" ]]; then
    chown "$TARGET_USER:staff" "$OPENCLAW_DIR"
    chown "$TARGET_USER:staff" "$ENV_FILE"
fi
chmod 600 "$ENV_FILE"

log_info "API keys configured successfully."
log_info "File permissions set to 600."

# Verify
echo ""
echo "Environment file created at: $ENV_FILE"
echo "Keys configured:"
[[ -n "$ANTHROPIC_KEY" ]] && echo "  - ANTHROPIC_API_KEY"
[[ -n "$OPENAI_KEY" ]] && echo "  - OPENAI_API_KEY"
[[ -n "$GOOGLE_KEY" ]] && echo "  - GOOGLE_API_KEY"
[[ -n "$TAVILY_KEY" ]] && echo "  - TAVILY_API_KEY"
[[ -n "$TELEGRAM_TOKEN" ]] && echo "  - TELEGRAM_BOT_TOKEN"
[[ -n "$DISCORD_TOKEN" ]] && echo "  - DISCORD_BOT_TOKEN"
