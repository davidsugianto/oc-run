#!/bin/bash
# create-user.sh - Create dedicated openclaw user account
# Usage: sudo bash scripts/create-user.sh

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

USERNAME="openclaw"
USER_HOME="/Users/$USERNAME"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    log_error "This script must be run as root (use sudo)."
    exit 1
fi

# Check if user already exists
if id "$USERNAME" &>/dev/null; then
    log_warn "User '$USERNAME' already exists."
    log_info "User details:"
    id "$USERNAME"
    log_info "Home directory: $USER_HOME"
    if [[ -d "$USER_HOME" ]]; then
        log_info "Home directory exists."
    else
        log_warn "Home directory does not exist. Creating..."
        createhomedir -c -u "$USERNAME"
    fi
    exit 0
fi

log_info "Creating user '$USERNAME'..."

# Generate a random password (user won't need to log in interactively)
PASSWORD=$(openssl rand -base64 24)

# Find the next available UniqueID
LAST_UID=$(dscl . -list /Users UniqueID | awk '{print $2}' | sort -n | tail -1)
NEXT_UID=$((LAST_UID + 1))

# Find the next available PrimaryGroupID (standard users are typically in group 20 'staff')
PRIMARY_GID=20

# Create the user
dscl . -create /Users/$USERNAME
dscl . -create /Users/$USERNAME UserShell /bin/bash
dscl . -create /Users/$USERNAME RealName "OpenClaw Agent"
dscl . -create /Users/$USERNAME UniqueID $NEXT_UID
dscl . -create /Users/$USERNAME PrimaryGroupID $PRIMARY_GID
dscl . -create /Users/$USERNAME NFSHomeDirectory $USER_HOME
dscl . -create /Users/$USERNAME AuthenticationHint "OpenClaw service account"

# Set password
dscl . -passwd /Users/$USERNAME "$PASSWORD"

# Create home directory
createhomedir -c -u "$USERNAME"

# Set permissions on home directory
chown -R $USERNAME:staff $USER_HOME
chmod 755 $USER_HOME

# Hide user from login screen (optional, but recommended for service accounts)
defaults write /Library/Preferences/com.apple.loginwindow HiddenUsersList -array-add "$USERNAME"

log_info "User '$USERNAME' created successfully."
log_info "User ID: $NEXT_UID"
log_info "Group ID: $PRIMARY_GID"
log_info "Home directory: $USER_HOME"
log_info ""
log_warn "Note: A random password was set. The user is hidden from the login screen."
log_warn "If you need to log in as this user, use: su - $USERNAME"
