.PHONY: help install install-systemd install-systemd-system install-cron config test status logs clean uninstall uninstall-system

# Default target
.DEFAULT_GOAL := help

# Colors
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[1;33m
RED := \033[0;31m
NC := \033[0m

# Variables
SCRIPT_DIR := $(shell pwd)
ENV_FILE := $(SCRIPT_DIR)/.env
SETUP_SCRIPT := $(SCRIPT_DIR)/scripts/setup.sh
CONFIG_SCRIPT := $(SCRIPT_DIR)/scripts/config.sh
INSTALL_SYSTEMD := $(SCRIPT_DIR)/scripts/install_systemd.sh
UNINSTALL_SYSTEMD := $(SCRIPT_DIR)/scripts/uninstall_systemd.sh

help: ## Show this help message
	@echo "$(BLUE)IPv64.net DynDNS Client - Makefile Commands$(NC)"
	@echo ""
	@echo "$(GREEN)Installation:$(NC)"
	@echo "  make install                - Interactive installation (systemd or cron)"
	@echo "  make install-systemd        - Install with systemd for current user"
	@echo "  make install-systemd-system - Install with systemd system-wide (requires sudo)"
	@echo "  make install-cron           - Install with cron"
	@echo ""
	@echo "$(GREEN)Configuration:$(NC)"
	@echo "  make config          - Create or update .env configuration"
	@echo "  make test            - Test the current configuration"
	@echo ""
	@echo "$(GREEN)Management:$(NC)"
	@echo "  make status          - Show service status"
	@echo "  make logs            - View logs (live)"
	@echo "  make run             - Run the update script manually"
	@echo ""
	@echo "$(GREEN)Uninstallation:$(NC)"
	@echo "  make uninstall        - Remove systemd/cron configuration"
	@echo "  make uninstall-system - Remove system-wide systemd installation (requires sudo)"
	@echo "  make clean            - Remove generated files (logs, cache, etc.)"
	@echo ""
	@echo "$(GREEN)Help:$(NC)"
	@echo "  make help            - Show this help message"
	@echo ""

install: ## Interactive installation
	@echo "$(BLUE)Starting interactive installation...$(NC)"
	@$(SETUP_SCRIPT)

install-systemd: check-config ## Install with systemd for current user
	@echo "$(BLUE)Installing with systemd (user mode)...$(NC)"
	@chmod +x $(SCRIPT_DIR)/dyndns_update.sh
	@chmod +x $(INSTALL_SYSTEMD)
	@$(INSTALL_SYSTEMD) --user
	@echo ""
	@echo "$(GREEN)Installation complete!$(NC)"
	@echo "Use 'make status' to check the timer status"
	@echo "Use 'make logs' to view logs"

install-systemd-system: check-config ## Install with systemd system-wide (requires sudo)
	@echo "$(BLUE)Installing with systemd (system-wide)...$(NC)"
	@chmod +x $(SCRIPT_DIR)/dyndns_update.sh
	@chmod +x $(INSTALL_SYSTEMD)
	@if [ $$EUID -ne 0 ]; then \
		echo "$(YELLOW)System-wide installation requires sudo$(NC)"; \
		sudo $(INSTALL_SYSTEMD) --system; \
	else \
		$(INSTALL_SYSTEMD) --system; \
	fi
	@echo ""
	@echo "$(GREEN)Installation complete!$(NC)"
	@echo "Use 'sudo systemctl status dyndns-ipv64.timer' to check the timer status"
	@echo "Use 'sudo journalctl -u dyndns-ipv64.service -f' to view logs"

install-cron: check-config ## Install with cron
	@echo "$(BLUE)Installing with cron...$(NC)"
	@chmod +x $(SCRIPT_DIR)/dyndns_update.sh
	@echo ""
	@echo "$(YELLOW)Please add the following line to your crontab:$(NC)"
	@echo "$(GREEN)*/10 * * * * $(SCRIPT_DIR)/dyndns_update.sh$(NC)"
	@echo ""
	@echo "Open crontab with:"
	@echo "  crontab -e"
	@echo ""
	@read -p "Press Enter to open crontab now, or Ctrl+C to cancel..." dummy; \
	crontab -e || true

config: ## Create or update configuration
	@echo "$(BLUE)Starting configuration...$(NC)"
	@$(CONFIG_SCRIPT)

check-config: ## Check if .env exists
	@if [ ! -f "$(ENV_FILE)" ]; then \
		echo "$(RED)ERROR: Configuration file .env not found!$(NC)"; \
		echo "Please run 'make config' first to create the configuration."; \
		exit 1; \
	fi

test: check-config ## Test the configuration
	@echo "$(BLUE)Testing configuration...$(NC)"
	@chmod +x $(SCRIPT_DIR)/dyndns_update.sh
	@$(SCRIPT_DIR)/dyndns_update.sh
	@echo ""
	@echo "$(GREEN)Test complete!$(NC)"
	@echo "Check the output above for any errors."

run: check-config ## Run the update script manually
	@echo "$(BLUE)Running DynDNS update...$(NC)"
	@chmod +x $(SCRIPT_DIR)/dyndns_update.sh
	@$(SCRIPT_DIR)/dyndns_update.sh

status: ## Show service status
	@echo "$(BLUE)Checking service status...$(NC)"
	@if systemctl --user is-active dyndns-ipv64.timer &>/dev/null; then \
		echo "$(GREEN)systemd timer is active$(NC)"; \
		echo ""; \
		systemctl --user status dyndns-ipv64.timer --no-pager; \
		echo ""; \
		echo "$(BLUE)Next scheduled runs:$(NC)"; \
		systemctl --user list-timers dyndns-ipv64.timer --no-pager; \
	elif crontab -l 2>/dev/null | grep -q dyndns_update.sh; then \
		echo "$(GREEN)Cron job is configured$(NC)"; \
		echo ""; \
		echo "$(BLUE)Crontab entry:$(NC)"; \
		crontab -l | grep dyndns_update.sh; \
	else \
		echo "$(YELLOW)No automation configured$(NC)"; \
		echo "Run 'make install' to set up automation"; \
	fi

logs: ## View logs
	@echo "$(BLUE)Viewing logs...$(NC)"
	@if systemctl --user is-active dyndns-ipv64.timer &>/dev/null; then \
		echo "$(GREEN)Showing systemd logs (Ctrl+C to exit):$(NC)"; \
		journalctl --user -u dyndns-ipv64.service -f; \
	elif [ -f "$(SCRIPT_DIR)/dyndns.log" ]; then \
		echo "$(GREEN)Showing log file (Ctrl+C to exit):$(NC)"; \
		tail -f $(SCRIPT_DIR)/dyndns.log; \
	else \
		echo "$(YELLOW)No logs found$(NC)"; \
		echo "Run 'make run' first to generate logs"; \
	fi

uninstall: ## Uninstall systemd/cron configuration (user mode)
	@echo "$(BLUE)Uninstalling...$(NC)"
	@if systemctl --user is-active dyndns-ipv64.timer &>/dev/null; then \
		echo "$(YELLOW)Found systemd user installation$(NC)"; \
		chmod +x $(UNINSTALL_SYSTEMD); \
		$(UNINSTALL_SYSTEMD) --user; \
	elif crontab -l 2>/dev/null | grep -q dyndns_update.sh; then \
		echo "$(YELLOW)Found cron installation$(NC)"; \
		echo "Please remove the following line from your crontab:"; \
		crontab -l | grep dyndns_update.sh; \
		echo ""; \
		read -p "Press Enter to open crontab and remove it, or Ctrl+C to cancel..." dummy; \
		crontab -e || true; \
	else \
		echo "$(YELLOW)No user automation found$(NC)"; \
		echo "For system-wide installation, use 'make uninstall-system'"; \
	fi
	@echo "$(GREEN)Uninstallation complete!$(NC)"

uninstall-system: ## Uninstall system-wide systemd installation (requires sudo)
	@echo "$(BLUE)Uninstalling system-wide installation...$(NC)"
	@chmod +x $(UNINSTALL_SYSTEMD)
	@if [ $$EUID -ne 0 ]; then \
		sudo $(UNINSTALL_SYSTEMD) --system; \
	else \
		$(UNINSTALL_SYSTEMD) --system; \
	fi
	@echo "$(GREEN)Uninstallation complete!$(NC)"

clean: ## Remove generated files (logs, cache, etc.)
	@echo "$(BLUE)Cleaning generated files...$(NC)"
	@rm -f $(SCRIPT_DIR)/dyndns.log
	@rm -f $(SCRIPT_DIR)/dyndns.lock
	@rm -f $(SCRIPT_DIR)/current_ipv4.txt
	@rm -f $(SCRIPT_DIR)/current_ipv6.txt
	@echo "$(GREEN)Clean complete!$(NC)"
	@echo "$(YELLOW)Note: .env file was not removed$(NC)"
