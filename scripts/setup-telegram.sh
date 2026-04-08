#!/bin/bash
# setup-telegram.sh - Configure Telegram integration for OpenClaw (non-interactive)
# Usage: bash scripts/setup-telegram.sh --user-id TELEGRAM_ID [--enable] [--user TARGET_USER]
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
    echo "  --user-id ID       Telegram numeric user ID (from @userinfobot)"
    echo "  --enable           Enable Telegram channel"
    echo "  --disable          Disable Telegram channel"
    echo "  --pairing          Set DM policy to 'pairing' (default)"
    echo "  --allowlist        Set DM policy to 'allowlist'"
    echo "  --user USER        Target user (default: openclaw)"
    echo "  --help             Show this help message"
    echo ""
    echo "Example:"
    echo "  $0 --user-id 123456789 --enable --allowlist"
    exit 0
}

# Default values
TARGET_USER="openclaw"
TELEGRAM_USER_ID=""
ENABLE_TELEGRAM=false
DM_POLICY="pairing"

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --user-id)
            TELEGRAM_USER_ID="$2"
            shift 2
            ;;
        --enable)
            ENABLE_TELEGRAM=true
            shift
            ;;
        --disable)
            ENABLE_TELEGRAM=false
            shift
            ;;
        --pairing)
            DM_POLICY="pairing"
            shift
            ;;
        --allowlist)
            DM_POLICY="allowlist"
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

log_info "Configuring Telegram for user: $TARGET_USER"
log_info "Config file: $CONFIG_FILE"

# Unlock config if it's locked
if chflags -v nouchg "$CONFIG_FILE" 2>/dev/null; then
    log_info "Unlocked config file for editing."
fi

# Build jq update command
JQ_CMD="."

# Enable/disable Telegram
if [[ "$ENABLE_TELEGRAM" == "true" ]]; then
    JQ_CMD+=".channels.telegram.enabled = true"
else
    JQ_CMD+=".channels.telegram.enabled = false"
fi

# Set DM policy
JQ_CMD+=" | .channels.telegram.dmPolicy = \"$DM_POLICY\""

# Set allowlist if user ID provided
if [[ -n "$TELEGRAM_USER_ID" ]]; then
    if [[ "$DM_POLICY" == "allowlist" ]]; then
        JQ_CMD+=" | .channels.telegram.allowFrom = [$TELEGRAM_USER_ID]"
    else
        log_warn "User ID provided but DM policy is 'pairing'. Consider using --allowlist."
    fi
fi

# Apply updates
log_info "Updating configuration..."
jq "$JQ_CMD" "$CONFIG_FILE" > "${CONFIG_FILE}.tmp" && mv "${CONFIG_FILE}.tmp" "$CONFIG_FILE"

# Set permissions
chmod 600 "$CONFIG_FILE"
if [[ "$TARGET_USER" != "$(whoami)" ]]; then
    chown "$TARGET_USER:staff" "$CONFIG_FILE"
fi

# Re-lock config
log_info "Locking config file..."
chflags uchg "$CONFIG_FILE"

log_info "Telegram configuration updated successfully."

# Verify
echo ""
echo "Current Telegram configuration:"
jq '.channels.telegram' "$CONFIG_FILE"
