#!/bin/bash

# IPv64.net DynDNS systemd Installation Script
# This script installs and configures the systemd service and timer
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
    print_info "The script will ask for sudo password when needed."
    exit 1
fi

# Determine the installation directory (root directory)
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SYSTEMD_DIR="$ROOT_DIR/systemd"
print_info "Installation directory: $ROOT_DIR"

# Get current user
CURRENT_USER=$(whoami)
print_info "Installing for user: $CURRENT_USER"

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

# Create systemd user directory if it doesn't exist
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"
if [[ ! -d "$SYSTEMD_USER_DIR" ]]; then
    print_info "Creating systemd user directory: $SYSTEMD_USER_DIR"
    mkdir -p "$SYSTEMD_USER_DIR"
fi

# Generate service file from template
print_info "Generating service file from template..."
SERVICE_FILE="$SYSTEMD_USER_DIR/dyndns-ipv64.service"
sed -e "s|REPLACE_USER|$CURRENT_USER|g" \
    -e "s|REPLACE_INSTALL_DIR|$ROOT_DIR|g" \
    "$SYSTEMD_DIR/dyndns-ipv64.service.template" > "$SERVICE_FILE"

print_success "Service file created: $SERVICE_FILE"

# Copy timer file
print_info "Copying timer file..."
TIMER_FILE="$SYSTEMD_USER_DIR/dyndns-ipv64.timer"
cp "$SYSTEMD_DIR/dyndns-ipv64.timer" "$TIMER_FILE"
print_success "Timer file created: $TIMER_FILE"

# Reload systemd daemon
print_info "Reloading systemd daemon..."
systemctl --user daemon-reload

# Enable and start the timer
print_info "Enabling and starting the timer..."
systemctl --user enable dyndns-ipv64.timer
systemctl --user start dyndns-ipv64.timer

# Enable lingering for the user (so the timer runs even when user is not logged in)
print_info "Enabling lingering for user $CURRENT_USER..."
if command -v loginctl &> /dev/null; then
    # loginctl usually requires sudo
    if sudo loginctl enable-linger "$CURRENT_USER"; then
        print_success "Lingering enabled"
    else
        print_warning "Could not enable lingering. The timer will only run while you're logged in."
        print_info "To enable lingering manually, run: sudo loginctl enable-linger $CURRENT_USER"
    fi
else
    print_warning "loginctl not found. Lingering could not be enabled."
    print_info "The timer will only run while you're logged in."
fi

# Test the service
print_info "Testing the service..."
if systemctl --user start dyndns-ipv64.service; then
    print_success "Service test successful!"
else
    print_error "Service test failed! Check the logs with:"
    print_info "  journalctl --user -u dyndns-ipv64.service -n 50"
    exit 1
fi

# Show status
echo ""
print_success "Installation completed successfully!"
echo ""
print_info "Service and timer status:"
systemctl --user status dyndns-ipv64.timer --no-pager
echo ""
print_info "Next scheduled run:"
systemctl --user list-timers dyndns-ipv64.timer --no-pager
echo ""
print_info "Useful commands:"
echo "  - View logs:         journalctl --user -u dyndns-ipv64.service -f"
echo "  - Check timer:       systemctl --user status dyndns-ipv64.timer"
echo "  - Stop timer:        systemctl --user stop dyndns-ipv64.timer"
echo "  - Start timer:       systemctl --user start dyndns-ipv64.timer"
echo "  - Disable timer:     systemctl --user disable dyndns-ipv64.timer"
echo "  - Manual run:        systemctl --user start dyndns-ipv64.service"
echo ""