#!/bin/bash
# install-daemon.sh - Install OpenClaw as a macOS daemon/agent
# Usage: bash scripts/install-daemon.sh [--user TARGET_USER]
# Note: Run as the target user (openclaw) or specify --user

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
    echo "  --user USER        Target user (default: openclaw)"
    echo "  --stop             Stop the daemon"
    echo "  --restart          Restart the daemon"
    echo "  --uninstall        Remove the daemon"
    echo "  --help             Show this help message"
    exit 0
}

# Default values
TARGET_USER="${SUDO_USER:-$(whoami)}"
ACTION="install"

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --user)
            TARGET_USER="$2"
            shift 2
            ;;
        --stop)
            ACTION="stop"
            shift
            ;;
        --restart)
            ACTION="restart"
            shift
            ;;
        --uninstall)
            ACTION="uninstall"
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

# Determine paths
USER_HOME="/Users/$TARGET_USER"
LAUNCHAGENTS_DIR="$USER_HOME/Library/LaunchAgents"
PLIST_NAME="ai.openclaw.gateway.plist"
PLIST_DEST="$LAUNCHAGENTS_DIR/$PLIST_NAME"
LAUNCHD_LABEL="ai.openclaw.gateway"

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLIST_SOURCE="$SCRIPT_DIR/../config/$PLIST_NAME"

log_info "Target user: $TARGET_USER"
log_info "User home: $USER_HOME"

# Handle different actions
case $ACTION in
    stop)
        log_info "Stopping OpenClaw daemon..."
        launchctl bootout "gui/$(id -u $TARGET_USER)/$LAUNCHD_LABEL" 2>/dev/null || \
            log_warn "Daemon was not running or already stopped."
        log_info "Daemon stopped."
        exit 0
        ;;

    restart)
        log_info "Restarting OpenClaw daemon..."
        launchctl bootout "gui/$(id -u $TARGET_USER)/$LAUNCHD_LABEL" 2>/dev/null || true
        sleep 1
        launchctl bootstrap "gui/$(id -u $TARGET_USER)" "$PLIST_DEST" 2>/dev/null || \
            log_error "Failed to restart daemon. Is it installed?"
        log_info "Daemon restarted."
        exit 0
        ;;

    uninstall)
        log_info "Uninstalling OpenClaw daemon..."
        launchctl bootout "gui/$(id -u $TARGET_USER)/$LAUNCHD_LABEL" 2>/dev/null || true
        rm -f "$PLIST_DEST"
        log_info "Daemon uninstalled."
        exit 0
        ;;
esac

# Install action
log_info "Installing OpenClaw daemon..."

# Create LaunchAgents directory if needed
mkdir -p "$LAUNCHAGENTS_DIR"

# Check for OpenClaw binary
OPENCLAW_BIN=$(which openclaw 2>/dev/null || echo "/usr/local/bin/openclaw")
if [[ ! -x "$OPENCLAW_BIN" ]]; then
    log_warn "OpenClaw binary not found at expected location."
    log_info "Searching for openclaw..."
    OPENCLAW_BIN=$(find /usr/local -name openclaw -type f 2>/dev/null | head -1 || echo "")
    if [[ -z "$OPENCLAW_BIN" ]]; then
        log_error "OpenClaw binary not found. Please install OpenClaw first."
        exit 1
    fi
fi
log_info "OpenClaw binary: $OPENCLAW_BIN"

# Create logs directory
mkdir -p "$USER_HOME/.openclaw/logs"
if [[ "$TARGET_USER" != "$(whoami)" ]]; then
    chown -R "$TARGET_USER:staff" "$USER_HOME/.openclaw"
fi

# Copy or create plist
if [[ -f "$PLIST_SOURCE" ]]; then
    log_info "Copying launchd plist from config..."
    cp "$PLIST_SOURCE" "$PLIST_DEST"
    # Update the binary path in the plist
    sed -i '' "s|/usr/local/bin/openclaw|$OPENCLAW_BIN|g" "$PLIST_DEST"
else
    log_info "Creating launchd plist..."
    cat > "$PLIST_DEST" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LAUNCHD_LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$OPENCLAW_BIN</string>
        <string>start</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$USER_HOME/.openclaw/logs/openclaw.log</string>
    <key>StandardErrorPath</key>
    <string>$USER_HOME/.openclaw/logs/openclaw-error.log</string>
    <key>WorkingDirectory</key>
    <string>$USER_HOME</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>HOME</key>
        <string>$USER_HOME</string>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
    </dict>
    <key>ThrottleInterval</key>
    <integer>30</integer>
    <key>ProcessType</key>
    <string>Background</string>
</dict>
</plist>
EOF
fi

# Set permissions
if [[ "$TARGET_USER" != "$(whoami)" ]]; then
    chown "$TARGET_USER:staff" "$PLIST_DEST"
fi
chmod 644 "$PLIST_DEST"

# Load the daemon
log_info "Loading daemon..."
launchctl bootstrap "gui/$(id -u $TARGET_USER)" "$PLIST_DEST"

# Verify
sleep 2
if launchctl list | grep -q "$LAUNCHD_LABEL"; then
    log_info "Daemon installed and running successfully."
else
    log_warn "Daemon installed but may not be running. Check logs at:"
    log_warn "  $USER_HOME/.openclaw/logs/openclaw-error.log"
fi

echo ""
echo "Daemon status:"
echo "  Plist: $PLIST_DEST"
echo "  Label: $LAUNCHD_LABEL"
echo "  Logs:  $USER_HOME/.openclaw/logs/"
echo ""
echo "Useful commands:"
echo "  Check status:  launchctl list | grep openclaw"
echo "  Stop daemon:   $0 --stop --user $TARGET_USER"
echo "  Restart:       $0 --restart --user $TARGET_USER"
echo "  View logs:     tail -f $USER_HOME/.openclaw/logs/openclaw.log"
