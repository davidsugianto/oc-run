#!/bin/bash
# harden.sh - Security hardening for OpenClaw
# Usage: sudo -u openclaw -i bash /path/to/scripts/harden.sh
# Note: Must be run as the openclaw user

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

OPENCLAW_DIR="$HOME/.openclaw"
CONFIG_FILE="$OPENCLAW_DIR/openclaw.json"
ENV_FILE="$OPENCLAW_DIR/.env"
LOGS_DIR="$OPENCLAW_DIR/logs"

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SOURCE="$SCRIPT_DIR/../config/openclaw.json"

log_info "Starting security hardening..."

# Create .openclaw directory
log_info "Creating OpenClaw directory structure..."
mkdir -p "$OPENCLAW_DIR"
mkdir -p "$LOGS_DIR"

# Copy secure base config
log_info "Copying secure base configuration..."
if [[ -f "$CONFIG_SOURCE" ]]; then
    cp "$CONFIG_SOURCE" "$CONFIG_FILE"
else
    log_warn "Source config not found at $CONFIG_SOURCE, creating default..."
    cat > "$CONFIG_FILE" << 'EOF'
{
  "gateway": {
    "bind": "loopback",
    "port": 8765
  },
  "channels": {
    "telegram": {
      "enabled": false,
      "dmPolicy": "pairing",
      "allowFrom": []
    }
  },
  "skills": {
    "autoUpdate": false
  },
  "security": {
    "auditOnStartup": true,
    "sandboxMode": true
  },
  "logging": {
    "level": "info",
    "maxSize": "10M",
    "maxFiles": 7
  }
}
EOF
fi

# Create empty .env file if it doesn't exist
if [[ ! -f "$ENV_FILE" ]]; then
    log_info "Creating empty .env file..."
    touch "$ENV_FILE"
fi

# Set restrictive permissions
log_info "Setting file permissions..."
chmod 700 "$OPENCLAW_DIR"
chmod 700 "$LOGS_DIR"
chmod 600 "$CONFIG_FILE"
chmod 600 "$ENV_FILE"

# Enable macOS firewall
log_info "Enabling macOS firewall..."
# Note: This requires admin privileges, may fail if not run with sufficient rights
if /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate | grep -q "disabled"; then
    log_warn "Firewall is disabled. Enabling..."
    # This typically requires admin rights
    /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on 2>/dev/null || \
        log_warn "Could not enable firewall. Please enable manually in System Preferences."
else
    log_info "Firewall is already enabled."
fi

# Verify configuration
log_info "Verifying configuration..."
if command -v jq &> /dev/null; then
    BIND_SETTING=$(jq -r '.gateway.bind' "$CONFIG_FILE" 2>/dev/null || echo "not set")
    DM_POLICY=$(jq -r '.channels.telegram.dmPolicy' "$CONFIG_FILE" 2>/dev/null || echo "not set")

    log_info "Network binding: $BIND_SETTING"
    log_info "DM policy: $DM_POLICY"

    if [[ "$BIND_SETTING" != "loopback" ]]; then
        log_warn "Network binding is not set to 'loopback'. This is less secure."
    fi
else
    log_warn "jq not installed, skipping config verification."
fi

# Summary
log_info "Security hardening complete."
echo ""
echo "Directory structure:"
ls -la "$OPENCLAW_DIR"
echo ""
echo "Config file permissions:"
ls -la "$CONFIG_FILE"
