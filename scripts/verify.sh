#!/bin/bash
# verify.sh - Verify OpenClaw installation and security configuration
# Usage: bash scripts/verify.sh [--user TARGET_USER]
# Note: Run as the target user (openclaw) or specify --user

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_pass() { echo -e "${GREEN}[PASS]${NC} $1"; }
log_fail() { echo -e "${RED}[FAIL]${NC} $1"; }

usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --user USER        Target user (default: openclaw)"
    echo "  --fix              Attempt to fix issues automatically"
    echo "  --help             Show this help message"
    exit 0
}

# Default values
TARGET_USER="${SUDO_USER:-$(whoami)}"
FIX_MODE=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --user)
            TARGET_USER="$2"
            shift 2
            ;;
        --fix)
            FIX_MODE=true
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
OPENCLAW_DIR="$USER_HOME/.openclaw"
CONFIG_FILE="$OPENCLAW_DIR/openclaw.json"
ENV_FILE="$OPENCLAW_DIR/.env"
LOGS_DIR="$OPENCLAW_DIR/logs"
PLIST_DEST="$USER_HOME/Library/LaunchAgents/ai.openclaw.gateway.plist"
LAUNCHD_LABEL="ai.openclaw.gateway"

MIN_OPENCLAW_VERSION="2026.1.29"
CHECKS_PASSED=0
CHECKS_FAILED=0

log_info "Verifying OpenClaw installation for user: $TARGET_USER"
echo "========================================="

# Check 1: OpenClaw version
echo ""
log_info "Check 1: OpenClaw version"
if command -v openclaw &> /dev/null; then
    VERSION=$(openclaw --version 2>/dev/null || echo "unknown")
    if [[ "$VERSION" != "unknown" && "$VERSION" >= "$MIN_OPENCLAW_VERSION" ]]; then
        log_pass "OpenClaw version $VERSION (>= $MIN_OPENCLAW_VERSION)"
        ((CHECKS_PASSED++))
    else
        log_fail "OpenClaw version $VERSION is below minimum $MIN_OPENCLAW_VERSION (CVE-2026-25253)"
        ((CHECKS_FAILED++))
    fi
else
    log_fail "OpenClaw not found in PATH"
    ((CHECKS_FAILED++))
fi

# Check 2: Daemon status
echo ""
log_info "Check 2: Daemon status"
if launchctl list 2>/dev/null | grep -q "$LAUNCHD_LABEL"; then
    log_pass "Daemon is running"
    ((CHECKS_PASSED++))
else
    log_fail "Daemon is not running"
    ((CHECKS_FAILED++))
    if [[ "$FIX_MODE" == "true" ]]; then
        log_info "Attempting to start daemon..."
        launchctl bootstrap "gui/$(id -u $TARGET_USER)" "$PLIST_DEST" 2>/dev/null || true
    fi
fi

# Check 3: Directory permissions
echo ""
log_info "Check 3: Directory permissions"
if [[ -d "$OPENCLAW_DIR" ]]; then
    PERMS=$(stat -f "%Lp" "$OPENCLAW_DIR")
    if [[ "$PERMS" == "700" ]]; then
        log_pass ".openclaw directory permissions: 700"
        ((CHECKS_PASSED++))
    else
        log_fail ".openclaw directory permissions: $PERMS (expected 700)"
        ((CHECKS_FAILED++))
        if [[ "$FIX_MODE" == "true" ]]; then
            chmod 700 "$OPENCLAW_DIR"
            log_info "Fixed permissions to 700"
        fi
    fi
else
    log_fail ".openclaw directory does not exist"
    ((CHECKS_FAILED++))
fi

# Check 4: Config file permissions
echo ""
log_info "Check 4: Config file permissions"
if [[ -f "$CONFIG_FILE" ]]; then
    PERMS=$(stat -f "%Lp" "$CONFIG_FILE")
    if [[ "$PERMS" == "600" ]]; then
        log_pass "openclaw.json permissions: 600"
        ((CHECKS_PASSED++))
    else
        log_fail "openclaw.json permissions: $PERMS (expected 600)"
        ((CHECKS_FAILED++))
        if [[ "$FIX_MODE" == "true" ]]; then
            chmod 600 "$CONFIG_FILE"
            log_info "Fixed permissions to 600"
        fi
    fi
else
    log_fail "openclaw.json does not exist"
    ((CHECKS_FAILED++))
fi

# Check 5: Network binding
echo ""
log_info "Check 5: Network binding configuration"
if [[ -f "$CONFIG_FILE" ]] && command -v jq &> /dev/null; then
    BIND=$(jq -r '.gateway.bind' "$CONFIG_FILE" 2>/dev/null || echo "not set")
    if [[ "$BIND" == "loopback" ]]; then
        log_pass "Network binding: loopback (secure)"
        ((CHECKS_PASSED++))
    else
        log_fail "Network binding: $BIND (expected 'loopback')"
        ((CHECKS_FAILED++))
    fi
else
    log_warn "Cannot check network binding (jq not installed or config missing)"
fi

# Check 6: DM policy
echo ""
log_info "Check 6: DM policy configuration"
if [[ -f "$CONFIG_FILE" ]] && command -v jq &> /dev/null; then
    DM_POLICY=$(jq -r '.channels.telegram.dmPolicy' "$CONFIG_FILE" 2>/dev/null || echo "not set")
    if [[ "$DM_POLICY" == "pairing" || "$DM_POLICY" == "allowlist" ]]; then
        log_pass "DM policy: $DM_POLICY (secure)"
        ((CHECKS_PASSED++))
    else
        log_fail "DM policy: $DM_POLICY (expected 'pairing' or 'allowlist')"
        ((CHECKS_FAILED++))
    fi
else
    log_warn "Cannot check DM policy (jq not installed or config missing)"
fi

# Check 6b: Discord configuration (if enabled)
echo ""
log_info "Check 6b: Discord channel configuration"
if [[ -f "$CONFIG_FILE" ]] && command -v jq &> /dev/null; then
    DISCORD_ENABLED=$(jq -r '.channels.discord.enabled' "$CONFIG_FILE" 2>/dev/null || echo "false")
    if [[ "$DISCORD_ENABLED" == "true" ]]; then
        DISCORD_CLIENT_ID=$(jq -r '.channels.discord.clientId' "$CONFIG_FILE" 2>/dev/null || echo "")
        if [[ -n "$DISCORD_CLIENT_ID" && "$DISCORD_CLIENT_ID" != "null" && "$DISCORD_CLIENT_ID" != "" ]]; then
            log_pass "Discord is enabled with client ID configured"
            ((CHECKS_PASSED++))
        else
            log_fail "Discord is enabled but client ID is not configured"
            ((CHECKS_FAILED++))
        fi
        # Check if bot token exists in .env
        if [[ -f "$ENV_FILE" ]] && grep -q "DISCORD_BOT_TOKEN=" "$ENV_FILE" 2>/dev/null; then
            log_pass "Discord bot token found in .env"
        else
            log_warn "Discord bot token not found in .env"
        fi
    else
        log_info "Discord channel is not enabled (skipping)"
        ((CHECKS_PASSED++))
    fi
else
    log_warn "Cannot check Discord configuration (jq not installed or config missing)"
fi

# Check 7: No plaintext secrets in config
echo ""
log_info "Check 7: No plaintext secrets in config files"
SECRETS_FOUND=false
if [[ -f "$CONFIG_FILE" ]]; then
    if grep -qE "(api_key|password|secret|token)" "$CONFIG_FILE" 2>/dev/null; then
        # Check if any actual key patterns are present (not just key names)
        if grep -qE "(sk-[a-zA-Z0-9]{20,}|AIza[a-zA-Z0-9_-]{33,}|tvly-[a-zA-Z0-9]+)" "$CONFIG_FILE" 2>/dev/null; then
            log_fail "Potential plaintext secrets found in openclaw.json"
            SECRETS_FOUND=true
            ((CHECKS_FAILED++))
        fi
    fi
fi
if [[ "$SECRETS_FOUND" == "false" ]]; then
    log_pass "No plaintext secrets in config files"
    ((CHECKS_PASSED++))
fi

# Check 8: .env file exists and has correct permissions
echo ""
log_info "Check 8: .env file"
if [[ -f "$ENV_FILE" ]]; then
    PERMS=$(stat -f "%Lp" "$ENV_FILE")
    if [[ "$PERMS" == "600" ]]; then
        log_pass ".env file exists with permissions 600"
        ((CHECKS_PASSED++))
    else
        log_fail ".env file permissions: $PERMS (expected 600)"
        ((CHECKS_FAILED++))
        if [[ "$FIX_MODE" == "true" ]]; then
            chmod 600 "$ENV_FILE"
            log_info "Fixed permissions to 600"
        fi
    fi
else
    log_warn ".env file does not exist (API keys may not be configured)"
fi

# Check 9: Security audit
echo ""
log_info "Check 9: OpenClaw security audit"
if command -v openclaw &> /dev/null; then
    if openclaw security audit 2>/dev/null; then
        log_pass "Security audit passed"
        ((CHECKS_PASSED++))
    else
        log_warn "Security audit reported issues (run 'openclaw security audit --deep' for details)"
    fi
else
    log_warn "Cannot run security audit (openclaw not found)"
fi

# Summary
echo ""
echo "========================================="
log_info "Verification Summary"
echo "  Checks passed: $CHECKS_PASSED"
echo "  Checks failed: $CHECKS_FAILED"
echo ""

if [[ $CHECKS_FAILED -eq 0 ]]; then
    log_pass "All verification checks passed!"
    exit 0
else
    log_fail "Some verification checks failed."
    if [[ "$FIX_MODE" == "false" ]]; then
        echo "  Run with --fix to attempt automatic fixes."
    fi
    exit 1
fi
