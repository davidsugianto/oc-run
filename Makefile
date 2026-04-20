# OpenClaw E2E Setup Makefile
# Usage: make [target]

.PHONY: all prerequisites create-user harden setup-keys setup-telegram setup-discord install-daemon install-skills verify setup-briefing clean uninstall help update

# Default target
all: prerequisites create-user harden install-daemon install-skills verify
	@echo ""
	@echo "========================================="
	@echo "OpenClaw installation complete!"
	@echo "========================================="
	@echo ""
	@echo "Next steps:"
	@echo "  1. Configure API keys: make setup-keys ANTHROPIC_KEY=xxx TAVILY_KEY=xxx"
	@echo "  2. Configure Telegram:  make setup-telegram TELEGRAM_USER_ID=123456789"
	@echo "  3. Configure Discord:   make setup-discord DISCORD_TOKEN=xxx DISCORD_CLIENT_ID=xxx"
	@echo "  4. Test the agent:      openclaw status"
	@echo ""

# Step 1: Install prerequisites
prerequisites:
	@echo "[Step 1] Installing prerequisites..."
	bash scripts/prerequisites.sh

# Step 2: Create dedicated user
create-user:
	@echo "[Step 2] Creating openclaw user..."
	sudo bash scripts/create-user.sh

# Step 3: Security hardening
harden:
	@echo "[Step 3] Applying security hardening..."
	sudo -u openclaw -i bash $(PWD)/scripts/harden.sh

# Step 4: Setup API keys (requires environment variables)
setup-keys:
	@echo "[Step 4] Configuring API keys..."
ifndef ANTHROPIC_KEY
	$(error ANTHROPIC_KEY is required)
endif
ifndef TAVILY_KEY
	$(error TAVILY_KEY is required)
endif
	bash scripts/setup-keys.sh --anthropic "$(ANTHROPIC_KEY)" --tavily "$(TAVILY_KEY)" $(if $(TELEGRAM_TOKEN),--telegram "$(TELEGRAM_TOKEN)")

# Step 5: Setup Telegram
setup-telegram:
	@echo "[Step 5] Configuring Telegram..."
ifndef TELEGRAM_USER_ID
	$(error TELEGRAM_USER_ID is required)
endif
	bash scripts/setup-telegram.sh --user-id "$(TELEGRAM_USER_ID)" --enable --allowlist

# Step 6: Setup Discord
setup-discord:
	@echo "[Step 6] Configuring Discord..."
ifndef DISCORD_TOKEN
	$(error DISCORD_TOKEN is required)
endif
ifndef DISCORD_CLIENT_ID
	$(error DISCORD_CLIENT_ID is required)
endif
	bash scripts/setup-discord.sh --bot-token "$(DISCORD_TOKEN)" --client-id "$(DISCORD_CLIENT_ID)" $(if $(DISCORD_GUILD_ID),--guild-id "$(DISCORD_GUILD_ID)") --enable

# Step 7: Install daemon
install-daemon:
	@echo "[Step 7] Installing daemon..."
	sudo -u openclaw -i bash $(PWD)/scripts/install-daemon.sh

# Step 8: Install skills
install-skills:
	@echo "[Step 8] Installing skills..."
	sudo -u openclaw -i bash $(PWD)/scripts/install-skills.sh

# Step 9: Verify installation
verify:
	@echo "[Step 9] Verifying installation..."
	sudo -u openclaw -i bash $(PWD)/scripts/verify.sh

# Step 11: Setup daily briefing
setup-briefing:
	@echo "[Step 11] Configuring daily briefing..."
ifndef BRIEFING_TIME
	BRIEFING_TIME="07:00"
endif
	bash scripts/setup-briefing.sh --time "$(BRIEFING_TIME)" $(if $(BRIEFING_PROMPT),--prompt "$(BRIEFING_PROMPT)")

# Stop the daemon
stop:
	@echo "Stopping OpenClaw daemon..."
	bash scripts/install-daemon.sh --stop

# Restart the daemon
restart:
	@echo "Restarting OpenClaw daemon..."
	bash scripts/install-daemon.sh --restart

# Run security audit
audit:
	@echo "Running security audit..."
	sudo -u openclaw -i openclaw security audit --deep

# Fix verification issues
fix:
	@echo "Fixing verification issues..."
	sudo -u openclaw -i bash $(PWD)/scripts/verify.sh --fix

# Update OpenClaw
update:
	@echo "Updating OpenClaw..."
	npm update -g openclaw
	@echo "Updating skills..."
	sudo -u openclaw -i npx clawhub update --all
	@echo "Running security audit..."
	sudo -u openclaw -i openclaw security audit --deep

# Clean/Uninstall
clean: stop
	@echo "Removing OpenClaw configuration..."
	sudo -u openclaw -i rm -rf /Users/openclaw/.openclaw
	@echo "OpenClaw configuration removed. To fully uninstall, also remove the openclaw user."

uninstall: clean
	@echo "Uninstalling OpenClaw..."
	npm uninstall -g openclaw
	@echo "Removing openclaw user..."
	sudo dscl . -delete /Users/openclaw
	sudo rm -rf /Users/openclaw
	@echo "OpenClaw fully uninstalled."

# View logs
logs:
	@echo "OpenClaw logs:"
	@sudo -u openclaw -i tail -100 /Users/openclaw/.openclaw/logs/openclaw.log

logs-error:
	@echo "OpenClaw error logs:"
	@sudo -u openclaw -i tail -100 /Users/openclaw/.openclaw/logs/openclaw-error.log

# Status
status:
	@echo "OpenClaw status:"
	@sudo -u openclaw -i openclaw status 2>/dev/null || echo "OpenClaw not running"
	@echo ""
	@echo "Daemon status:"
	@sudo -u openclaw -i launchctl list | grep openclaw || echo "Daemon not loaded"

# Help
help:
	@echo "OpenClaw E2E Setup - Available targets:"
	@echo ""
	@echo "Installation:"
	@echo "  all              - Full installation (default)"
	@echo "  prerequisites    - Install Node.js, jq, OpenClaw"
	@echo "  create-user      - Create openclaw user account"
	@echo "  harden           - Apply security hardening"
	@echo "  setup-keys       - Configure API keys (requires ANTHROPIC_KEY, TAVILY_KEY)"
	@echo "  setup-telegram   - Configure Telegram (requires TELEGRAM_USER_ID)"
	@echo "  setup-discord    - Configure Discord (requires DISCORD_TOKEN, DISCORD_CLIENT_ID)"
	@echo "  install-daemon   - Install and start the daemon"
	@echo "  install-skills   - Install recommended skills"
	@echo "  verify           - Verify installation"
	@echo "  setup-briefing   - Configure daily briefing"
	@echo ""
	@echo "Management:"
	@echo "  stop             - Stop the daemon"
	@echo "  restart          - Restart the daemon"
	@echo "  status           - Check status"
	@echo "  logs             - View logs"
	@echo "  logs-error       - View error logs"
	@echo "  audit            - Run security audit"
	@echo "  update           - Update OpenClaw and skills"
	@echo "  fix              - Fix verification issues"
	@echo ""
	@echo "Cleanup:"
	@echo "  clean            - Remove configuration"
	@echo "  uninstall        - Full uninstall including user"
	@echo ""
	@echo "Examples:"
	@echo "  make setup-keys ANTHROPIC_KEY=sk-ant-xxx TAVILY_KEY=tvly-xxx"
	@echo "  make setup-telegram TELEGRAM_USER_ID=123456789"
	@echo "  make setup-discord DISCORD_TOKEN=MTk4Nj... DISCORD_CLIENT_ID=123456..."
	@echo "  make setup-briefing BRIEFING_TIME=08:00"
