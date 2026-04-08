#!/bin/bash
# setup-briefing.sh - Configure daily briefing for OpenClaw (non-interactive)
# Usage: bash scripts/setup-briefing.sh --time HH:MM [--prompt "Custom prompt"] [--user TARGET_USER]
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
    echo "  --time TIME        Briefing time in HH:MM format (default: 07:00)"
    echo "  --days DAYS        Days to run: weekdays, daily, or cron format (default: weekdays)"
    echo "  --prompt TEXT      Custom briefing prompt"
    echo "  --channel CH       Channel to use: telegram, email (default: telegram)"
    echo "  --user USER        Target user (default: openclaw)"
    echo "  --disable          Disable daily briefing"
    echo "  --help             Show this help message"
    echo ""
    echo "Example:"
    echo "  $0 --time 07:00 --days weekdays"
    echo "  $0 --time 08:30 --prompt 'Morning briefing with weather and calendar'"
    exit 0
}

# Default values
TARGET_USER="openclaw"
BRIEFING_TIME="07:00"
DAYS="weekdays"
BRIEFING_PROMPT="Good morning. Give me a briefing: today's weather, my calendar, and a summary of important unread emails. Keep it concise."
CHANNEL="telegram"
DISABLE=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --time)
            BRIEFING_TIME="$2"
            shift 2
            ;;
        --days)
            DAYS="$2"
            shift 2
            ;;
        --prompt)
            BRIEFING_PROMPT="$2"
            shift 2
            ;;
        --channel)
            CHANNEL="$2"
            shift 2
            ;;
        --user)
            TARGET_USER="$2"
            shift 2
            ;;
        --disable)
            DISABLE=true
            shift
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

log_info "Configuring daily briefing for user: $TARGET_USER"
log_info "Config file: $CONFIG_FILE"

# Convert time to cron format
HOUR=$(echo "$BRIEFING_TIME" | cut -d: -f1)
MINUTE=$(echo "$BRIEFING_TIME" | cut -d: -f2)

# Convert days to cron format
case $DAYS in
    weekdays)
        CRON_DAYS="1-5"
        ;;
    daily|everyday)
        CRON_DAYS="*"
        ;;
    weekends)
        CRON_DAYS="0,6"
        ;;
    *)
        # Assume it's already in cron format
        CRON_DAYS="$DAYS"
        ;;
esac

CRON_SCHEDULE="$MINUTE $HOUR * * $CRON_DAYS"

log_info "Cron schedule: $CRON_SCHEDULE"

# Unlock config if it's locked
if chflags -v nouchg "$CONFIG_FILE" 2>/dev/null; then
    log_info "Unlocked config file for editing."
fi

# Escape the prompt for jq
ESCAPED_PROMPT=$(echo "$BRIEFING_PROMPT" | sed 's/"/\\"/g')

if [[ "$DISABLE" == "true" ]]; then
    log_info "Disabling daily briefing..."
    jq '.cron = []' "$CONFIG_FILE" > "${CONFIG_FILE}.tmp" && mv "${CONFIG_FILE}.tmp" "$CONFIG_FILE"
else
    log_info "Configuring daily briefing..."

    # Build cron entry
    CRON_ENTRY=$(cat <<EOF
{
  "schedule": "$CRON_SCHEDULE",
  "prompt": "$ESCAPED_PROMPT",
  "channel": "$CHANNEL",
  "enabled": true
}
EOF
)

    # Update config
    jq ".cron = [$CRON_ENTRY]" "$CONFIG_FILE" > "${CONFIG_FILE}.tmp" && mv "${CONFIG_FILE}.tmp" "$CONFIG_FILE"
fi

# Set permissions
chmod 600 "$CONFIG_FILE"
if [[ "$TARGET_USER" != "$(whoami)" ]]; then
    chown "$TARGET_USER:staff" "$CONFIG_FILE"
fi

# Re-lock config
log_info "Locking config file..."
chflags uchg "$CONFIG_FILE"

if [[ "$DISABLE" == "true" ]]; then
    log_info "Daily briefing disabled successfully."
else
    log_info "Daily briefing configured successfully."
fi

# Verify
echo ""
echo "Current briefing configuration:"
jq '.cron' "$CONFIG_FILE" 2>/dev/null || echo "(none configured)"
