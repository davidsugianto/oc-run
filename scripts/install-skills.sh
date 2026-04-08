#!/bin/bash
# install-skills.sh - Install OpenClaw skills
# Usage: bash scripts/install-skills.sh [--user TARGET_USER] [--skills SKILL1,SKILL2,...]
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
    echo "  --user USER           Target user (default: openclaw)"
    echo "  --skills SKILLS       Comma-separated list of skills to install"
    echo "  --recommended         Install recommended skill set (default)"
    echo "  --all                 Install all available skills"
    echo "  --audit               Run security audit after installation"
    echo "  --help                Show this help message"
    echo ""
    echo "Recommended skills:"
    echo "  clawsec-suite    - Security scanner (installed first)"
    echo "  tavily-search    - AI-optimized web search"
    echo "  gog              - Google Workspace (Gmail, Calendar, Drive)"
    echo "  apple-reminders  - Native macOS reminders"
    echo ""
    echo "Optional skills:"
    echo "  shopify          - E-commerce monitoring"
    echo "  supabase         - Database queries"
    echo "  n8n              - Workflow automation"
    echo "  alpaca-trading   - Stock trading (paper mode)"
    echo "  x-twitter        - Social monitoring"
    exit 0
}

# Default values
TARGET_USER="${SUDO_USER:-$(whoami)}"
INSTALL_MODE="recommended"
RUN_AUDIT=true
CUSTOM_SKILLS=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --user)
            TARGET_USER="$2"
            shift 2
            ;;
        --skills)
            CUSTOM_SKILLS="$2"
            INSTALL_MODE="custom"
            shift 2
            ;;
        --recommended)
            INSTALL_MODE="recommended"
            shift
            ;;
        --all)
            INSTALL_MODE="all"
            shift
            ;;
        --audit)
            RUN_AUDIT=true
            shift
            ;;
        --no-audit)
            RUN_AUDIT=false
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

# Skill sets
RECOMMENDED_SKILLS=("clawsec-suite" "tavily-search" "gog" "apple-reminders")
OPTIONAL_SKILLS=("shopify" "supabase" "n8n" "alpaca-trading" "x-twitter")

# Determine which skills to install
SKILLS_TO_INSTALL=()
case $INSTALL_MODE in
    recommended)
        SKILLS_TO_INSTALL=("${RECOMMENDED_SKILLS[@]}")
        ;;
    all)
        SKILLS_TO_INSTALL=("${RECOMMENDED_SKILLS[@]}" "${OPTIONAL_SKILLS[@]}")
        ;;
    custom)
        IFS=',' read -ra SKILLS_TO_INSTALL <<< "$CUSTOM_SKILLS"
        ;;
esac

log_info "Target user: $TARGET_USER"
log_info "Installation mode: $INSTALL_MODE"
log_info "Skills to install: ${SKILLS_TO_INSTALL[*]}"

# Check if openclaw is available
if ! command -v openclaw &> /dev/null; then
    log_error "OpenClaw not found. Run prerequisites.sh first."
    exit 1
fi

# Check if npx is available (for clawhub)
if ! command -v npx &> /dev/null; then
    log_error "npx not found. Node.js may not be installed correctly."
    exit 1
fi

log_info "Installing skills..."

# Install clawsec-suite first if it's in the list (security scanner)
if [[ " ${SKILLS_TO_INSTALL[*]} " =~ " clawsec-suite " ]]; then
    log_info "Installing clawsec-suite (security scanner) first..."
    npx clawhub install clawsec-suite || log_warn "Failed to install clawsec-suite"
    # Remove from array to avoid double install
    SKILLS_TO_INSTALL=("${SKILLS_TO_INSTALL[@]/clawsec-suite/}")
    SKILLS_TO_INSTALL=("${SKILLS_TO_INSTALL[@]}" ) # Remove empty elements
fi

# Install remaining skills
for skill in "${SKILLS_TO_INSTALL[@]}"; do
    if [[ -n "$skill" ]]; then
        log_info "Installing $skill..."
        npx clawhub install "$skill" || log_warn "Failed to install $skill"
    fi
done

# Run security audit if requested
if [[ "$RUN_AUDIT" == "true" ]]; then
    log_info "Running security audit..."
    openclaw security audit --deep || log_warn "Security audit reported issues"
fi

log_info "Skill installation complete."

# List installed skills
echo ""
echo "Installed skills:"
openclaw skills list 2>/dev/null || echo "  (Unable to list skills)"
