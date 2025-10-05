#!/bin/bash

# IPv64.net DynDNS Update Script
# Supports IPv4 and IPv6
# Author: Jakob Schattka
# Version: 1.0

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"
IPV4_FILE="${SCRIPT_DIR}/current_ipv4.txt"
IPV6_FILE="${SCRIPT_DIR}/current_ipv6.txt"
LOG_FILE="${SCRIPT_DIR}/dyndns.log"
LOCK_FILE="${SCRIPT_DIR}/dyndns.lock"

# Default values
API_TIMEOUT=10
LOG_LEVEL="INFO"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function for logging
log_message() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    # Check log level
    case "$LOG_LEVEL" in
        "DEBUG") ;;
        "INFO") [[ "$level" == "DEBUG" ]] && return ;;
        "WARN") [[ "$level" == "DEBUG" || "$level" == "INFO" ]] && return ;;
        "ERROR") [[ "$level" != "ERROR" ]] && return ;;
    esac

    # Write to log file
    echo "[$timestamp] [$level] $message" >> "$LOG_FILE"

    # Output to console (with colors)
    case "$level" in
        "ERROR") echo -e "${RED}[ERROR]${NC} $message" ;;
        "WARN")  echo -e "${YELLOW}[WARN]${NC} $message" ;;
        "INFO")  echo -e "${GREEN}[INFO]${NC} $message" ;;
        "DEBUG") echo "[DEBUG] $message" ;;
    esac
}

# Function to load configuration
load_config() {
    if [[ ! -f "$ENV_FILE" ]]; then
        log_message "ERROR" "Configuration file $ENV_FILE not found!"
        exit 1
    fi

    # Load .env file
    set -a
    source "$ENV_FILE"
    set +a

    # Check required fields
    if [[ -z "$API_KEY" || "$API_KEY" == "YOUR_API_KEY_HERE" ]]; then
        log_message "ERROR" "API_KEY not configured in $ENV_FILE!"
        exit 1
    fi

    if [[ -z "$DOMAINS" || "$DOMAINS" == "domain1.ipv64.net,domain2.ipv64.net,domain3.ipv64.net" ]]; then
        log_message "ERROR" "DOMAINS not configured in $ENV_FILE!"
        exit 1
    fi

    log_message "DEBUG" "Configuration loaded: DOMAINS=$DOMAINS, API_TIMEOUT=$API_TIMEOUT, LOG_LEVEL=$LOG_LEVEL"
}

# Function for lock mechanism
create_lock() {
    if [[ -f "$LOCK_FILE" ]]; then
        local pid=$(cat "$LOCK_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            log_message "WARN" "Script already running with PID $pid"
            exit 1
        else
            log_message "WARN" "Stale lock file found, removing"
            rm -f "$LOCK_FILE"
        fi
    fi

    echo $$ > "$LOCK_FILE"
    log_message "DEBUG" "Lock file created with PID $$"
}

# Function to remove lock
remove_lock() {
    if [[ -f "$LOCK_FILE" ]]; then
        rm -f "$LOCK_FILE"
        log_message "DEBUG" "Lock file removed"
    fi
}

# Function to get current IPv4 address
get_current_ipv4() {
    local ipv4

    # Try to get IPv4 address
    ipv4=$(curl -s --connect-timeout "$API_TIMEOUT" icanhazip.com 2>/dev/null)

    # Check if we received a valid IPv4 address
    if [[ "$ipv4" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        log_message "DEBUG" "Current IPv4 address determined: $ipv4"
        echo "$ipv4"
        return 0
    else
        log_message "ERROR" "Could not determine valid IPv4 address"
        return 1
    fi
}

# Function to get current IPv6 address
get_current_ipv6() {
    local ipv6

    # Try to get IPv6 address
    ipv6=$(curl -s -6 --connect-timeout "$API_TIMEOUT" icanhazip.com 2>/dev/null)

    # Check if we received a valid IPv6 address
    if [[ "$ipv6" =~ ^([0-9a-fA-F]{0,4}:){2,7}[0-9a-fA-F]{0,4}$ ]]; then
        log_message "DEBUG" "Current IPv6 address determined: $ipv6"
        echo "$ipv6"
        return 0
    else
        log_message "ERROR" "Could not determine valid IPv6 address"
        return 1
    fi
}

# Function to read saved IP address
get_saved_ip() {
    local ip_file="$1"

    if [[ -f "$ip_file" ]]; then
        local saved_ip=$(cat "$ip_file")
        log_message "DEBUG" "Saved IP from $ip_file: $saved_ip"
        echo "$saved_ip"
    else
        log_message "DEBUG" "No saved IP found in $ip_file"
        echo ""
    fi
}

# Function to save IP address
save_ip() {
    local ip="$1"
    local ip_file="$2"

    echo "$ip" > "$ip_file"
    log_message "DEBUG" "IP $ip saved to $ip_file"
}

# Function to update DNS address via IPv64.net API
update_dns_record() {
    local ip="$1"
    local domain="$2"
    local ip_type="$3"  # "A" for IPv4, "AAAA" for IPv6

    log_message "INFO" "Updating $ip_type record for $domain with $ip"

    # API call based on IPv64.net documentation
    # Format: https://ipv64.net/update.php?apikey=API_KEY&domain=DOMAIN&ip=IP
    local api_url="https://ipv64.net/update.php"
    local response

    response=$(curl -s --connect-timeout "$API_TIMEOUT" \
        -G \
        --data-urlencode "apikey=$API_KEY" \
        --data-urlencode "domain=$domain" \
        --data-urlencode "ip=$ip" \
        "$api_url" 2>/dev/null)

    local curl_exit_code=$?

    if [[ $curl_exit_code -ne 0 ]]; then
        log_message "ERROR" "cURL error during API call for $domain: $curl_exit_code"
        return 1
    fi

    # Check API response
    if [[ "$response" =~ "good" || "$response" =~ "nochg" ]]; then
        log_message "INFO" "DNS update for $domain successful: $response"
        return 0
    else
        log_message "ERROR" "DNS update for $domain failed: $response"
        return 1
    fi
}

# Main function
main() {
    # Create lock
    create_lock

    # Remove lock when script exits
    trap remove_lock EXIT

    # Load configuration
    load_config

    log_message "INFO" "DynDNS update script started"

    # Convert comma-separated domains to array
    IFS=',' read -ra DOMAIN_ARRAY <<< "$DOMAINS"

    # Determine current IPv4 address
    local current_ipv4
    if current_ipv4=$(get_current_ipv4); then
        local saved_ipv4=$(get_saved_ip "$IPV4_FILE")

        if [[ "$current_ipv4" != "$saved_ipv4" ]]; then
            log_message "INFO" "IPv4 address has changed: $saved_ipv4 -> $current_ipv4"

            # Update all domains with the new IPv4 address
            for domain in "${DOMAIN_ARRAY[@]}"; do
                # Remove whitespace
                domain=$(echo "$domain" | xargs)

                if update_dns_record "$current_ipv4" "$domain" "A"; then
                    log_message "INFO" "IPv4 address for $domain successfully updated"
                else
                    log_message "ERROR" "Error updating IPv4 address for $domain"
                fi
            done

            # Save the new IPv4 address only after all domains have been updated successfully
            save_ip "$current_ipv4" "$IPV4_FILE"
            log_message "INFO" "IPv4 address successfully updated for all domains"
        else
            log_message "DEBUG" "IPv4 address unchanged: $current_ipv4"
        fi
    else
        log_message "ERROR" "Could not determine current IPv4 address"
    fi

    # Determine current IPv6 address
    local current_ipv6
    if current_ipv6=$(get_current_ipv6); then
        local saved_ipv6=$(get_saved_ip "$IPV6_FILE")

        if [[ "$current_ipv6" != "$saved_ipv6" ]]; then
            log_message "INFO" "IPv6 address has changed: $saved_ipv6 -> $current_ipv6"

            # Update all domains with the new IPv6 address
            for domain in "${DOMAIN_ARRAY[@]}"; do
                # Remove whitespace
                domain=$(echo "$domain" | xargs)

                if update_dns_record "$current_ipv6" "$domain" "AAAA"; then
                    log_message "INFO" "IPv6 address for $domain successfully updated"
                else
                    log_message "ERROR" "Error updating IPv6 address for $domain"
                fi
            done

            # Save the new IPv6 address only after all domains have been updated successfully
            save_ip "$current_ipv6" "$IPV6_FILE"
            log_message "INFO" "IPv6 address successfully updated for all domains"
        else
            log_message "DEBUG" "IPv6 address unchanged: $current_ipv6"
        fi
    else
        log_message "ERROR" "Could not determine current IPv6 address"
    fi

    log_message "INFO" "DynDNS update script finished"
}

# Execute script
main "$@"
