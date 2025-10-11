#!/bin/bash

# IPv64.net DynDNS Configuration Helper
# This script helps you create or update the .env configuration file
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
ENV_FILE="$ROOT_DIR/.env"
ENV_EXAMPLE="$ROOT_DIR/.env.example"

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

# Function to read input with default value
read_with_default() {
    local prompt="$1"
    local default="$2"
    local value

    if [[ -n "$default" ]]; then
        read -p "$prompt [$default]: " value
        echo "${value:-$default}"
    else
        read -p "$prompt: " value
        echo "$value"
    fi
}

# Welcome message
clear
print_header "IPv64.net DynDNS Configuration"

# Check if .env already exists
if [[ -f "$ENV_FILE" ]]; then
    print_warning "Configuration file already exists: $ENV_FILE"
    echo ""
    if ! ask_yes_no "Do you want to overwrite it?" "n"; then
        echo ""
        print_info "Opening existing configuration in editor..."
        echo ""
        "${EDITOR:-nano}" "$ENV_FILE"
        print_success "Configuration saved!"
        exit 0
    fi
    # Backup existing file
    backup_file="${ENV_FILE}.backup.$(date +%Y%m%d_%H%M%S)"
    cp "$ENV_FILE" "$backup_file"
    print_info "Backup created: $backup_file"
fi

echo "This wizard will help you create a configuration file."
echo ""
print_info "You will need:"
echo "  - Your IPv64.net domain(s)"
echo "  - Your IPv64.net API key(s)"
echo ""
echo "To get your API key:"
echo "  1. Log in to https://ipv64.net"
echo "  2. Go to the DynDNS section"
echo "  3. Copy your API key for each domain"
echo ""
read -p "Press Enter to continue..."

# Start configuration
print_header "Domain Configuration"

declare -a domains
declare -a api_keys
domain_count=0

echo "You can configure multiple domains."
echo "Each domain needs its own API key."
echo ""

while true; do
    domain_num=$((domain_count + 1))

    echo ""
    echo -e "${BLUE}Domain $domain_num:${NC}"
    echo ""

    # Ask for domain
    domain=$(read_with_default "Enter domain" "")

    if [[ -z "$domain" ]]; then
        if [[ $domain_count -eq 0 ]]; then
            print_error "You must configure at least one domain!"
            continue
        else
            break
        fi
    fi

    # Validate domain format (basic check)
    if [[ ! "$domain" =~ ^[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
        print_warning "Domain format looks unusual. Make sure it's correct."
        if ! ask_yes_no "Continue with this domain?" "y"; then
            continue
        fi
    fi

    # Ask for API key
    api_key=$(read_with_default "Enter API key for $domain" "")

    if [[ -z "$api_key" ]]; then
        print_error "API key cannot be empty!"
        continue
    fi

    # Validate API key length (basic check)
    if [[ ${#api_key} -lt 10 ]]; then
        print_warning "API key seems too short. Make sure it's correct."
        if ! ask_yes_no "Continue with this API key?" "y"; then
            continue
        fi
    fi

    # Store domain and API key
    domains+=("$domain")
    api_keys+=("$api_key")
    domain_count=$((domain_count + 1))

    print_success "Domain $domain_num configured"

    # Ask if user wants to add more domains
    echo ""
    if ! ask_yes_no "Do you want to add another domain?" "n"; then
        break
    fi
done

# Optional settings
print_header "Optional Settings"

echo "The following settings are optional and have sensible defaults."
echo ""

# API timeout
api_timeout=$(read_with_default "API timeout in seconds" "10")

# Log level
echo ""
echo "Log levels: DEBUG, INFO, WARN, ERROR"
log_level=$(read_with_default "Log level" "INFO")

# IPv4 provider
echo ""
ipv4_provider=$(read_with_default "IPv4 address provider" "ifconfig.co")

# IPv6 provider
ipv6_provider=$(read_with_default "IPv6 address provider" "ifconfig.co")

# DNS verification
echo ""
verify_dns="true"
if ! ask_yes_no "Enable DNS verification after updates?" "y"; then
    verify_dns="false"
fi

# Write configuration file
print_header "Saving Configuration"

print_info "Writing configuration to $ENV_FILE..."

cat > "$ENV_FILE" << EOF
# IPv64.net DynDNS Configuration
# Generated on $(date)

# Domain configuration
EOF

# Add all domains
for i in "${!domains[@]}"; do
    domain_num=$((i + 1))
    cat >> "$ENV_FILE" << EOF
DOMAIN${domain_num}="${domains[$i]}"
API_KEY${domain_num}="${api_keys[$i]}"

EOF
done

# Add optional settings
cat >> "$ENV_FILE" << EOF
# Optional settings
API_TIMEOUT=$api_timeout
LOG_LEVEL=$log_level

# IP address providers
IPV4_PROVIDER=$ipv4_provider
IPV6_PROVIDER=$ipv6_provider

# DNS verification (true/false)
VERIFY_DNS=$verify_dns
EOF

print_success "Configuration saved to $ENV_FILE"

# Summary
print_header "Configuration Summary"

echo "Configured domains: $domain_count"
for i in "${!domains[@]}"; do
    domain_num=$((i + 1))
    echo "  $domain_num. ${domains[$i]}"
done
echo ""
echo "Optional settings:"
echo "  - API timeout: ${api_timeout}s"
echo "  - Log level: $log_level"
echo "  - IPv4 provider: $ipv4_provider"
echo "  - IPv6 provider: $ipv6_provider"
echo "  - DNS verification: $verify_dns"
echo ""

# Offer to test
if ask_yes_no "Do you want to test the configuration now?" "y"; then
    echo ""
    print_info "Testing configuration..."
    echo ""

    if "$ROOT_DIR/dyndns_update.sh"; then
        echo ""
        print_success "Configuration test successful!"
    else
        echo ""
        print_error "Configuration test failed!"
        print_info "Please check the error messages above"
        echo ""
        if ask_yes_no "Do you want to edit the configuration?" "y"; then
            "${EDITOR:-nano}" "$ENV_FILE"
        fi
        exit 1
    fi
fi

echo ""
print_success "Configuration complete!"
echo ""
echo "Next steps:"
echo "  - Run 'make install' to set up automation"
echo "  - Run 'make test' to test the configuration"
echo "  - Run 'make run' for a manual update"
echo ""