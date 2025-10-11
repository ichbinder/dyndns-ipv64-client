#!/bin/bash

# IPv64.net DynDNS Interactive Setup Script
# This script guides you through the installation process
# Author: Jakob Schattka
# Version: 1.0

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Root directory (parent of scripts/)
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_DIR="$ROOT_DIR/scripts"
ENV_FILE="$ROOT_DIR/.env"

# Function to print colored messages
print_header() {
    echo ""
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}========================================${NC}"
    echo ""
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to ask yes/no questions
ask_yes_no() {
    local prompt="$1"
    local default="${2:-n}"
    local answer

    if [[ "$default" == "y" ]]; then
        prompt="$prompt [Y/n]: "
    else
        prompt="$prompt [y/N]: "
    fi

    read -p "$prompt" answer
    answer="${answer:-$default}"

    [[ "$answer" =~ ^[Yy]$ ]]
}

# Welcome message
clear
print_header "IPv64.net DynDNS Client Setup"
echo "This script will guide you through the installation process."
echo ""

# Step 1: Check if .env exists
print_header "Step 1: Configuration"

if [[ -f "$ENV_FILE" ]]; then
    print_info "Configuration file already exists: $ENV_FILE"
    if ask_yes_no "Do you want to reconfigure it?" "n"; then
        "$SCRIPTS_DIR/config.sh"
    else
        print_info "Using existing configuration"
    fi
else
    print_info "No configuration file found. Let's create one!"
    echo ""
    if ask_yes_no "Do you want to configure now?" "y"; then
        "$SCRIPTS_DIR/config.sh"
    else
        print_error "Configuration is required for installation"
        echo "Run 'make config' or './scripts/config.sh' to configure later"
        exit 1
    fi
fi

# Verify .env exists
if [[ ! -f "$ENV_FILE" ]]; then
    print_error "Configuration file not created. Aborting installation."
    exit 1
fi

# Step 2: Test configuration
print_header "Step 2: Test Configuration"

print_info "Testing your configuration..."
echo ""

if "$ROOT_DIR/dyndns_update.sh"; then
    print_success "Configuration test successful!"
else
    print_error "Configuration test failed!"
    echo ""
    if ask_yes_no "Do you want to fix the configuration?" "y"; then
        "$SCRIPTS_DIR/config.sh"
        echo ""
        print_info "Please run 'make install' again after fixing the configuration"
        exit 1
    else
        print_error "Installation aborted"
        exit 1
    fi
fi

# Step 3: Choose automation method
print_header "Step 3: Choose Automation Method"

echo "How do you want to automate the DynDNS updates?"
echo ""
echo "1) systemd (recommended for Linux)"
echo "   - Better logging integration"
echo "   - Automatic retry on failure"
echo "   - Easy monitoring and control"
echo "   - Runs every 10 minutes by default"
echo ""
echo "2) cron"
echo "   - Simple and traditional"
echo "   - Works on all Unix-like systems"
echo "   - Manual configuration needed"
echo ""
echo "3) Skip automation (manual only)"
echo ""

read -p "Enter your choice [1-3]: " choice

case "$choice" in
    1)
        print_header "Step 4: Installing with systemd"

        # Check if systemd is available
        if ! command -v systemctl &> /dev/null; then
            print_error "systemd is not available on this system!"
            print_info "Please choose cron instead or run the script manually"
            exit 1
        fi

        chmod +x "$SCRIPTS_DIR/install_systemd.sh"
        if "$SCRIPTS_DIR/install_systemd.sh"; then
            print_success "Installation completed successfully!"
            echo ""
            echo "Useful commands:"
            echo "  make status  - Check timer status"
            echo "  make logs    - View logs"
            echo "  make run     - Manual run"
        else
            print_error "Installation failed!"
            exit 1
        fi
        ;;

    2)
        print_header "Step 4: Installing with cron"

        chmod +x "$ROOT_DIR/dyndns_update.sh"

        echo ""
        print_info "Add the following line to your crontab:"
        echo ""
        echo -e "${GREEN}*/10 * * * * $ROOT_DIR/dyndns_update.sh${NC}"
        echo ""
        echo "This will run the script every 10 minutes."
        echo ""

        if ask_yes_no "Do you want to open crontab now?" "y"; then
            echo ""
            print_info "Opening crontab editor..."
            print_info "Add the line above and save the file"
            echo ""
            read -p "Press Enter to continue..."
            crontab -e || true

            echo ""
            if crontab -l 2>/dev/null | grep -q "dyndns_update.sh"; then
                print_success "Cron job appears to be configured!"
            else
                print_warning "Could not verify cron job configuration"
                print_info "Please make sure you added the line to crontab"
            fi
        else
            print_info "You can configure cron later with: crontab -e"
        fi
        ;;

    3)
        print_header "Step 4: Manual Setup"

        chmod +x "$ROOT_DIR/dyndns_update.sh"

        print_info "No automation configured"
        print_info "You can run the script manually with:"
        echo "  make run"
        echo "  or"
        echo "  ./dyndns_update.sh"
        echo ""
        print_info "To set up automation later, run: make install"
        ;;

    *)
        print_error "Invalid choice"
        exit 1
        ;;
esac

# Final message
print_header "Setup Complete!"

echo "Your IPv64.net DynDNS client is now ready!"
echo ""
echo "Next steps:"
echo "  - Check status: make status"
echo "  - View logs:    make logs"
echo "  - Manual run:   make run"
echo "  - Get help:     make help"
echo ""
print_success "Happy DynDNS updating!"
echo ""
