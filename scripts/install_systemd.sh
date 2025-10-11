#!/bin/bash

# IPv64.net DynDNS systemd Installation Script
# This script installs and configures the systemd service and timer
# Supports both user and system-wide installation
# Author: Jakob Schattka
# Version: 2.0

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored messages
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

print_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --system    Install system-wide (requires root, runs for all users)"
    echo "  --user      Install for current user only (default)"
    echo "  --help      Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                    # Install for current user"
    echo "  sudo $0 --system      # Install system-wide"
}

# Parse command line arguments
INSTALL_MODE="user"
while [[ $# -gt 0 ]]; do
    case $1 in
        --system)
            INSTALL_MODE="system"
            shift
            ;;
        --user)
            INSTALL_MODE="user"
            shift
            ;;
        --help)
            print_usage
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            print_usage
            exit 1
            ;;
    esac
done

# Check permissions based on installation mode
if [[ "$INSTALL_MODE" == "system" ]]; then
    if [[ $EUID -ne 0 ]]; then
        print_error "System-wide installation requires root privileges!"
        print_info "Please run: sudo $0 --system"
        exit 1
    fi
    print_info "Installing system-wide (for all users)"
else
    if [[ $EUID -eq 0 ]]; then
        print_warning "You are running this script as root!"
        echo ""
        echo "You have two options:"
        echo "  1) System-wide installation (RECOMMENDED)"
        echo "     - Runs for all users"
        echo "     - Installs to /etc/systemd/system/"
        echo ""
        echo "  2) User installation (NOT recommended as root)"
        echo "     - Runs only for root user"
        echo "     - Installs to /root/.config/systemd/user/"
        echo "     - May fail with 'No medium found' error"
        echo ""
        read -p "Choose option [1/2] (default: 1): " -r choice
        echo ""

        # Default to option 1 if empty
        choice=${choice:-1}

        case "$choice" in
            1|y|Y|yes|Yes|YES)
                print_info "Switching to system-wide installation"
                INSTALL_MODE="system"
                ;;
            2|n|N|no|No|NO)
                print_error "User installation as root is not supported!"
                print_info "systemctl --user cannot run as root (no user session bus)"
                echo ""
                echo "Please choose one of these options:"
                echo "  1. Run this script again and choose option 1 (system-wide)"
                echo "  2. Run without sudo for actual user installation"
                exit 1
                ;;
            *)
                print_error "Invalid option: $choice"
                print_info "Please run again and choose 1 or 2"
                exit 1
                ;;
        esac
    fi

    if [[ "$INSTALL_MODE" == "user" ]]; then
        print_info "Installing for current user"
    else
        print_info "Installing system-wide (for all users)"
    fi
fi

# Determine the installation directory (root directory)
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SYSTEMD_DIR="$ROOT_DIR/systemd"
print_info "Installation directory: $ROOT_DIR"

# Set variables based on installation mode
if [[ "$INSTALL_MODE" == "system" ]]; then
    # System-wide installation
    SYSTEMD_TARGET_DIR="/etc/systemd/system"
    SYSTEMCTL_CMD="systemctl"
    CURRENT_USER="${SUDO_USER:-root}"
    INSTALL_USER="$CURRENT_USER"
else
    # User installation
    SYSTEMD_TARGET_DIR="$HOME/.config/systemd/user"
    SYSTEMCTL_CMD="systemctl --user"
    CURRENT_USER=$(whoami)
    INSTALL_USER="$CURRENT_USER"
fi

print_info "Installing for user: $INSTALL_USER"

# Check if systemd is available
if ! command -v systemctl &> /dev/null; then
    print_error "systemd is not available on this system!"
    print_info "This script requires systemd. You may want to use cron instead."
    print_info "See README.md for cron setup instructions."
    exit 1
fi

# Check if .env file exists
if [[ ! -f "$ROOT_DIR/.env" ]]; then
    print_error "Configuration file .env not found!"
    print_info "Please copy .env.example to .env and configure it first:"
    print_info "  cp .env.example .env"
    print_info "  nano .env"
    exit 1
fi

# Check if dyndns_update.sh exists and is executable
if [[ ! -f "$ROOT_DIR/dyndns_update.sh" ]]; then
    print_error "Main script dyndns_update.sh not found!"
    exit 1
fi

if [[ ! -x "$ROOT_DIR/dyndns_update.sh" ]]; then
    print_info "Making dyndns_update.sh executable..."
    chmod +x "$ROOT_DIR/dyndns_update.sh"
fi

# Check if template file exists
if [[ ! -f "$SYSTEMD_DIR/dyndns-ipv64.service.template" ]]; then
    print_error "Template file dyndns-ipv64.service.template not found!"
    exit 1
fi

# Check if timer file exists
if [[ ! -f "$SYSTEMD_DIR/dyndns-ipv64.timer" ]]; then
    print_error "Timer file dyndns-ipv64.timer not found!"
    exit 1
fi

# Create systemd directory if it doesn't exist
if [[ ! -d "$SYSTEMD_TARGET_DIR" ]]; then
    print_info "Creating systemd directory: $SYSTEMD_TARGET_DIR"
    mkdir -p "$SYSTEMD_TARGET_DIR"
fi

# Generate service file from template
print_info "Generating service file from template..."
SERVICE_FILE="$SYSTEMD_TARGET_DIR/dyndns-ipv64.service"
sed -e "s|REPLACE_USER|$INSTALL_USER|g" \
    -e "s|REPLACE_INSTALL_DIR|$ROOT_DIR|g" \
    "$SYSTEMD_DIR/dyndns-ipv64.service.template" > "$SERVICE_FILE"

print_success "Service file created: $SERVICE_FILE"

# Copy timer file
print_info "Copying timer file..."
TIMER_FILE="$SYSTEMD_TARGET_DIR/dyndns-ipv64.timer"
cp "$SYSTEMD_DIR/dyndns-ipv64.timer" "$TIMER_FILE"
print_success "Timer file created: $TIMER_FILE"

# Reload systemd daemon
print_info "Reloading systemd daemon..."
$SYSTEMCTL_CMD daemon-reload

# Enable and start the timer
print_info "Enabling and starting the timer..."
$SYSTEMCTL_CMD enable dyndns-ipv64.timer
$SYSTEMCTL_CMD start dyndns-ipv64.timer

# Enable lingering for user mode (so the timer runs even when user is not logged in)
if [[ "$INSTALL_MODE" == "user" ]]; then
    print_info "Enabling lingering for user $INSTALL_USER..."
    if command -v loginctl &> /dev/null; then
        # loginctl usually requires sudo
        if sudo loginctl enable-linger "$INSTALL_USER"; then
            print_success "Lingering enabled"
        else
            print_warning "Could not enable lingering. The timer will only run while you're logged in."
            print_info "To enable lingering manually, run: sudo loginctl enable-linger $INSTALL_USER"
        fi
    else
        print_warning "loginctl not found. Lingering could not be enabled."
        print_info "The timer will only run while you're logged in."
    fi
fi

# Test the service
print_info "Testing the service..."
if $SYSTEMCTL_CMD start dyndns-ipv64.service; then
    print_success "Service test successful!"
else
    print_error "Service test failed! Check the logs with:"
    if [[ "$INSTALL_MODE" == "system" ]]; then
        print_info "  journalctl -u dyndns-ipv64.service -n 50"
    else
        print_info "  journalctl --user -u dyndns-ipv64.service -n 50"
    fi
    exit 1
fi

# Show status
echo ""
print_success "Installation completed successfully!"
echo ""
print_info "Service and timer status:"
$SYSTEMCTL_CMD status dyndns-ipv64.timer --no-pager
echo ""
print_info "Next scheduled run:"
$SYSTEMCTL_CMD list-timers dyndns-ipv64.timer --no-pager
echo ""
print_info "Useful commands:"
if [[ "$INSTALL_MODE" == "system" ]]; then
    echo "  - View logs:         journalctl -u dyndns-ipv64.service -f"
    echo "  - Check timer:       systemctl status dyndns-ipv64.timer"
    echo "  - Stop timer:        systemctl stop dyndns-ipv64.timer"
    echo "  - Start timer:       systemctl start dyndns-ipv64.timer"
    echo "  - Disable timer:     systemctl disable dyndns-ipv64.timer"
    echo "  - Manual run:        systemctl start dyndns-ipv64.service"
else
    echo "  - View logs:         journalctl --user -u dyndns-ipv64.service -f"
    echo "  - Check timer:       systemctl --user status dyndns-ipv64.timer"
    echo "  - Stop timer:        systemctl --user stop dyndns-ipv64.timer"
    echo "  - Start timer:       systemctl --user start dyndns-ipv64.timer"
    echo "  - Disable timer:     systemctl --user disable dyndns-ipv64.timer"
    echo "  - Manual run:        systemctl --user start dyndns-ipv64.service"
fi
echo ""