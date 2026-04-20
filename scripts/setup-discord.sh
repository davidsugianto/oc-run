#!/bin/bash
# setup-discord.sh - Configure Discord integration for OpenClaw (non-interactive)
# Usage: bash scripts/setup-discord.sh --bot-token TOKEN --client-id ID [--guild-id ID] [--user USER]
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
    echo "  --bot-token TOKEN  Discord bot token (from Discord Developer Portal)"
    echo "  --client-id ID     Discord application client ID"
    echo "  --guild-id ID      Discord server/guild ID (optional, restricts to one server)"
    echo "  --enable           Enable Discord channel (default)"
    echo "  --disable          Disable Discord channel"
    echo "  --user USER        Target user (default: openclaw)"
    echo "  --help             Show this help message"
    echo ""
    echo "Setup Instructions:"
    echo "  1. Go to https://discord.com/developers/applications"
    echo "  2. Create a new application"
    echo "  3. Navigate to 'Bot' section and create a bot"
    echo "  4. Copy the bot token"
    echo "  5. Navigate to 'General Information' and copy the Application ID (client ID)"
    echo "  6. Enable 'Message Content Intent' in the Bot section"
    echo "  7. Use OAuth2 > URL Generator to invite the bot to your server"
    echo "     - Scopes: bot, applications.commands"
    echo "     - Permissions: Send Messages, Read Messages, Use Slash Commands"
    echo ""
    echo "Example:"
    echo "  $0 --bot-token 'MTk4NjIyNDgzNDc...' --client-id '123456789012345678' --enable"
    exit 0
}

# Default values
TARGET_USER="openclaw"
DISCORD_BOT_TOKEN=""
DISCORD_CLIENT_ID=""
DISCORD_GUILD_ID=""
ENABLE_DISCORD=true

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --bot-token)
            DISCORD_BOT_TOKEN="$2"
            shift 2
            ;;
        --client-id)
            DISCORD_CLIENT_ID="$2"
            shift 2
            ;;
        --guild-id)
            DISCORD_GUILD_ID="$2"
            shift 2
            ;;
        --enable)
            ENABLE_DISCORD=true
            shift
            ;;
        --disable)
            ENABLE_DISCORD=false
            shift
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

# Determine target directory
if [[ "$TARGET_USER" == "$(whoami)" ]]; then
    OPENCLAW_DIR="$HOME/.openclaw"
else
    OPENCLAW_DIR="/Users/$TARGET_USER/.openclaw"
fi

CONFIG_FILE="$OPENCLAW_DIR/openclaw.json"
ENV_FILE="$OPENCLAW_DIR/.env"

# Check if config file exists
if [[ ! -f "$CONFIG_FILE" ]]; then
    log_error "Config file not found at $CONFIG_FILE"
    log_error "Run harden.sh first to create the base configuration."
    exit 1
fi

# Check for jq
if ! command -v jq &> /dev/null; then
    log_error "jq is required but not installed. Run prerequisites.sh first."
    exit 1
fi

log_info "Configuring Discord for user: $TARGET_USER"
log_info "Config file: $CONFIG_FILE"

# Unlock config if it's locked
if chflags -v nouchg "$CONFIG_FILE" 2>/dev/null; then
    log_info "Unlocked config file for editing."
fi

# Build jq update command for config
JQ_CMD="."

# Enable/disable Discord
if [[ "$ENABLE_DISCORD" == "true" ]]; then
    JQ_CMD+=".channels.discord.enabled = true"
else
    JQ_CMD+=".channels.discord.enabled = false"
fi

# Set client ID if provided
if [[ -n "$DISCORD_CLIENT_ID" ]]; then
    JQ_CMD+=" | .channels.discord.clientId = \"$DISCORD_CLIENT_ID\""
fi

# Set guild ID if provided (restricts bot to specific server)
if [[ -n "$DISCORD_GUILD_ID" ]]; then
    JQ_CMD+=" | .channels.discord.guildId = \"$DISCORD_GUILD_ID\""
fi

# Apply config updates
log_info "Updating configuration..."
jq "$JQ_CMD" "$CONFIG_FILE" > "${CONFIG_FILE}.tmp" && mv "${CONFIG_FILE}.tmp" "$CONFIG_FILE"

# Set permissions on config
chmod 600 "$CONFIG_FILE"
if [[ "$TARGET_USER" != "$(whoami)" ]]; then
    chown "$TARGET_USER:staff" "$CONFIG_FILE"
fi

# Add bot token to .env if provided
if [[ -n "$DISCORD_BOT_TOKEN" ]]; then
    log_info "Adding Discord bot token to .env..."

    # Create .env if it doesn't exist, or append to existing
    if [[ -f "$ENV_FILE" ]]; then
        # Remove existing DISCORD_BOT_TOKEN if present
        grep -v "^DISCORD_BOT_TOKEN=" "$ENV_FILE" > "${ENV_FILE}.tmp" || true
        echo "DISCORD_BOT_TOKEN=$DISCORD_BOT_TOKEN" >> "${ENV_FILE}.tmp"
        mv "${ENV_FILE}.tmp" "$ENV_FILE"
    else
        echo "DISCORD_BOT_TOKEN=$DISCORD_BOT_TOKEN" > "$ENV_FILE"
    fi

    # Set permissions
    chmod 600 "$ENV_FILE"
    if [[ "$TARGET_USER" != "$(whoami)" ]]; then
        chown "$TARGET_USER:staff" "$ENV_FILE"
    fi

    log_info "Discord bot token added to .env"
fi

# Re-lock config
log_info "Locking config file..."
chflags uchg "$CONFIG_FILE"

log_info "Discord configuration updated successfully."

# Verify
echo ""
echo "Current Discord configuration:"
jq '.channels.discord' "$CONFIG_FILE"

# Print invite URL helper
if [[ -n "$DISCORD_CLIENT_ID" ]]; then
    echo ""
    log_info "To invite your bot to a Discord server, use this URL:"
    echo "https://discord.com/api/oauth2/authorize?client_id=${DISCORD_CLIENT_ID}&permissions=2048&scope=bot%20applications.commands"
    echo ""
    log_info "Required permissions: Send Messages, Read Message History, Use Slash Commands"
fi
