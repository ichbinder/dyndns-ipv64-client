#!/bin/bash

# IPv64.net DynDNS systemd Uninstallation Script
# This script removes the systemd service and timer
# Author: Jakob Schattka
# Version: 1.0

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

# Check if script is run with sudo/root
if [[ $EUID -eq 0 ]]; then
    print_error "This script should NOT be run as root or with sudo!"
    exit 1
fi

# Get current user
CURRENT_USER=$(whoami)
print_info "Uninstalling for user: $CURRENT_USER"

# Check if systemd is available
if ! command -v systemctl &> /dev/null; then
    print_error "systemd is not available on this system!"
    exit 1
fi

# Systemd user directory
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"

# Check if service and timer exist
SERVICE_FILE="$SYSTEMD_USER_DIR/dyndns-ipv64.service"
TIMER_FILE="$SYSTEMD_USER_DIR/dyndns-ipv64.timer"

if [[ ! -f "$SERVICE_FILE" && ! -f "$TIMER_FILE" ]]; then
    print_warning "No systemd files found. Nothing to uninstall."
    exit 0
fi

# Stop the timer if it's running
if systemctl --user is-active --quiet dyndns-ipv64.timer; then
    print_info "Stopping timer..."
    systemctl --user stop dyndns-ipv64.timer
    print_success "Timer stopped"
fi

# Disable the timer if it's enabled
if systemctl --user is-enabled --quiet dyndns-ipv64.timer 2>/dev/null; then
    print_info "Disabling timer..."
    systemctl --user disable dyndns-ipv64.timer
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
systemctl --user daemon-reload

# Reset failed state if any
systemctl --user reset-failed 2>/dev/null || true

print_success "Uninstallation completed successfully!"
echo ""
print_info "Note: Lingering is still enabled for user $CURRENT_USER"
print_info "To disable lingering, run: sudo loginctl disable-linger $CURRENT_USER"
echo ""
print_info "The script files in $(dirname "${BASH_SOURCE[0]}") were not removed."
print_info "You can delete them manually if you no longer need them."
echo ""