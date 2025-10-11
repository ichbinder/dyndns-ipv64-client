#!/bin/bash

# IPv64.net DynDNS systemd Uninstallation Script
# This script removes the systemd service and timer
# Supports both user and system-wide removal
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
    echo "  --system    Uninstall system-wide installation (requires root)"
    echo "  --user      Uninstall user installation (default)"
    echo "  --help      Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                    # Uninstall user installation"
    echo "  sudo $0 --system      # Uninstall system-wide installation"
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
        print_error "System-wide uninstallation requires root privileges!"
        print_info "Please run: sudo $0 --system"
        exit 1
    fi
    print_info "Uninstalling system-wide installation"
else
    if [[ $EUID -eq 0 ]]; then
        print_error "User uninstallation should NOT be run as root!"
        print_info "Run without sudo for user uninstallation, or use --system for system-wide uninstallation"
        exit 1
    fi
    print_info "Uninstalling user installation"
fi

# Check if systemd is available
if ! command -v systemctl &> /dev/null; then
    print_error "systemd is not available on this system!"
    exit 1
fi

# Set variables based on installation mode
if [[ "$INSTALL_MODE" == "system" ]]; then
    SYSTEMD_TARGET_DIR="/etc/systemd/system"
    SYSTEMCTL_CMD="systemctl"
    CURRENT_USER="${SUDO_USER:-root}"
else
    SYSTEMD_TARGET_DIR="$HOME/.config/systemd/user"
    SYSTEMCTL_CMD="systemctl --user"
    CURRENT_USER=$(whoami)
fi

# Check if service and timer exist
SERVICE_FILE="$SYSTEMD_TARGET_DIR/dyndns-ipv64.service"
TIMER_FILE="$SYSTEMD_TARGET_DIR/dyndns-ipv64.timer"

if [[ ! -f "$SERVICE_FILE" && ! -f "$TIMER_FILE" ]]; then
    print_warning "No systemd files found. Nothing to uninstall."
    exit 0
fi

# Stop the timer if it's running
if $SYSTEMCTL_CMD is-active --quiet dyndns-ipv64.timer 2>/dev/null; then
    print_info "Stopping timer..."
    $SYSTEMCTL_CMD stop dyndns-ipv64.timer
    print_success "Timer stopped"
fi

# Disable the timer if it's enabled
if $SYSTEMCTL_CMD is-enabled --quiet dyndns-ipv64.timer 2>/dev/null; then
    print_info "Disabling timer..."
    $SYSTEMCTL_CMD disable dyndns-ipv64.timer
    print_success "Timer disabled"
fi

# Remove service file
if [[ -f "$SERVICE_FILE" ]]; then
    print_info "Removing service file..."
    rm "$SERVICE_FILE"
    print_success "Service file removed: $SERVICE_FILE"
fi

# Remove timer file
if [[ -f "$TIMER_FILE" ]]; then
    print_info "Removing timer file..."
    rm "$TIMER_FILE"
    print_success "Timer file removed: $TIMER_FILE"
fi

# Reload systemd daemon
print_info "Reloading systemd daemon..."
$SYSTEMCTL_CMD daemon-reload

# Reset failed state if any
$SYSTEMCTL_CMD reset-failed 2>/dev/null || true

print_success "Uninstallation completed successfully!"
echo ""
if [[ "$INSTALL_MODE" == "user" ]]; then
    print_info "Note: Lingering is still enabled for user $CURRENT_USER"
    print_info "To disable lingering, run: sudo loginctl disable-linger $CURRENT_USER"
    echo ""
fi
print_info "The script files were not removed."
print_info "You can delete them manually if you no longer need them."
echo ""