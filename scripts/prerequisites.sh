#!/bin/bash
# prerequisites.sh - Install OpenClaw dependencies
# Usage: bash scripts/prerequisites.sh

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

MIN_NODE_VERSION=20
MIN_OPENCLAW_VERSION="2026.1.29"

# Check if running on macOS
if [[ "$(uname)" != "Darwin" ]]; then
    log_error "This script is designed for macOS only."
    exit 1
fi

# Check for Homebrew
if ! command -v brew &> /dev/null; then
    log_info "Homebrew not found. Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Install Node.js 20+
log_info "Checking Node.js..."
if ! command -v node &> /dev/null; then
    log_info "Node.js not found. Installing via Homebrew..."
    brew install node
else
    NODE_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
    if [[ "$NODE_VERSION" -lt "$MIN_NODE_VERSION" ]]; then
        log_warn "Node.js version $NODE_VERSION found. Upgrading to version $MIN_NODE_VERSION+..."
        brew upgrade node
    else
        log_info "Node.js $(node -v) is installed."
    fi
fi

# Install jq
log_info "Checking jq..."
if ! command -v jq &> /dev/null; then
    log_info "jq not found. Installing via Homebrew..."
    brew install jq
else
    log_info "jq $(jq --version) is installed."
fi

# Install OpenClaw
log_info "Checking OpenClaw..."
if ! command -v openclaw &> /dev/null; then
    log_info "OpenClaw not found. Installing via npm..."
    npm install -g openclaw
else
    log_info "OpenClaw $(openclaw --version 2>/dev/null || echo 'unknown version') is installed."
fi

# Verify installations
log_info "Verifying installations..."
echo ""
echo "Versions installed:"
echo "  Node.js: $(node --version)"
echo "  npm:     $(npm --version)"
echo "  jq:      $(jq --version)"
echo "  OpenClaw: $(openclaw --version 2>/dev/null || echo 'unknown')"

# Check OpenClaw version against minimum patched version
OPENCLAW_VERSION=$(openclaw --version 2>/dev/null || echo "0.0.0")
if [[ "$OPENCLAW_VERSION" < "$MIN_OPENCLAW_VERSION" ]]; then
    log_warn "OpenClaw version $OPENCLAW_VERSION is below minimum patched version $MIN_OPENCLAW_VERSION"
    log_warn "This version may be vulnerable to CVE-2026-25253. Please upgrade."
else
    log_info "OpenClaw version meets minimum security patch requirement (>= $MIN_OPENCLAW_VERSION)."
fi

log_info "Prerequisites installation complete."
