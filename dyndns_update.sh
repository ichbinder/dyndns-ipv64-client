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
IPV4_PROVIDER="ifconfig.co"
IPV6_PROVIDER="ifconfig.co"
VERIFY_DNS="true"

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

    # Output to console (with colors) - use stderr to avoid interfering with command substitution
    case "$level" in
        "ERROR") echo -e "${RED}[ERROR]${NC} $message" >&2 ;;
        "WARN")  echo -e "${YELLOW}[WARN]${NC} $message" >&2 ;;
        "INFO")  echo -e "${GREEN}[INFO]${NC} $message" >&2 ;;
        "DEBUG") echo "[DEBUG] $message" >&2 ;;
    esac
}

# Function to load configuration
load_config() {
    if [[ ! -f "$ENV_FILE" ]]; then
        log_message "ERROR" "Configuration file $ENV_FILE not found!"
        exit 1
    fi

    # Read .env file line by line to handle special characters correctly
    while IFS= read -r line || [[ -n "$line" ]]; do
        # Skip comments and empty lines
        [[ "$line" =~ ^[[:space:]]*# ]] && continue
        [[ -z "${line// }" ]] && continue

        # Export variable if it has the format KEY=VALUE
        if [[ "$line" =~ ^[[:space:]]*([^=]+)=(.*)$ ]]; then
            export "${BASH_REMATCH[1]}"="${BASH_REMATCH[2]}"
        fi
    done < "$ENV_FILE"

    # Check if we have at least one domain configured
    local domain_count=0
    local i=1
    while true; do
        local domain_var="DOMAIN$i"
        local key_var="API_KEY$i"

        if [[ -n "${!domain_var}" && -n "${!key_var}" ]]; then
            # Remove quotes if present
            local domain="${!domain_var}"
            domain="${domain%\"}"
            domain="${domain#\"}"

            local api_key="${!key_var}"
            api_key="${api_key%\"}"
            api_key="${api_key#\"}"

            # Check for placeholder values
            if [[ "$domain" == "domain$i.ipv64.net" || "$api_key" == "YOUR_API_KEY_FOR_DOMAIN$i" ]]; then
                log_message "ERROR" "Domain $i or API key $i not configured in $ENV_FILE!"
                exit 1
            fi

            # Store in arrays
            DOMAINS[i-1]="$domain"
            API_KEYS[i-1]="$api_key"

            ((domain_count++))
            ((i++))
        else
            break
        fi
    done

    if [[ $domain_count -eq 0 ]]; then
        log_message "ERROR" "No domains configured in $ENV_FILE!"
        exit 1
    fi

    log_message "DEBUG" "Configuration loaded: $domain_count domains configured"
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

    log_message "DEBUG" "Trying to get IPv4 address from $IPV4_PROVIDER"
    ipv4=$(curl -s -4 --connect-timeout "$API_TIMEOUT" "$IPV4_PROVIDER" 2>/dev/null)

    # Check if we received a valid IPv4 address
    if [[ "$ipv4" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        log_message "DEBUG" "Current IPv4 address determined from $IPV4_PROVIDER: $ipv4"
        echo "$ipv4"
        return 0
    else
        log_message "ERROR" "Could not determine valid IPv4 address from $IPV4_PROVIDER"
        return 1
    fi
}

# Function to get current IPv6 address
get_current_ipv6() {
    local ipv6

    log_message "DEBUG" "Trying to get IPv6 address from $IPV6_PROVIDER"
    ipv6=$(curl -s -6 --connect-timeout "$API_TIMEOUT" "$IPV6_PROVIDER" 2>/dev/null)

    # Check if we received a valid IPv6 address
    if [[ "$ipv6" =~ ^([0-9a-fA-F]{0,4}:){2,7}[0-9a-fA-F]{0,4}$ ]]; then
        log_message "DEBUG" "Current IPv6 address determined from $IPV6_PROVIDER: $ipv6"
        echo "$ipv6"
        return 0
    else
        log_message "ERROR" "Could not determine valid IPv6 address from $IPV6_PROVIDER"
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

# Function to verify DNS update
verify_dns_update() {
    local domain="$1"
    local expected_ip="$2"
    local ip_type="$3"  # "A" for IPv4, "AAAA" for IPv6
    local max_attempts=3
    local attempt=1

    log_message "DEBUG" "Verifying $ip_type record for $domain with expected IP $expected_ip"

    while [[ $attempt -le $max_attempts ]]; do
        log_message "DEBUG" "DNS verification attempt $attempt/$max_attempts for $domain"

        local resolved_ip
        if [[ "$ip_type" == "A" ]]; then
            resolved_ip=$(dig +short -t A "$domain" 2>/dev/null | head -n1)
        else
            resolved_ip=$(dig +short -t AAAA "$domain" 2>/dev/null | head -n1)
        fi

        # Remove any trailing dots or whitespace
        resolved_ip=$(echo "$resolved_ip" | sed 's/\.$//' | xargs)

        log_message "DEBUG" "Resolved $ip_type for $domain: '$resolved_ip' (attempt $attempt)"

        if [[ "$resolved_ip" == "$expected_ip" ]]; then
            log_message "INFO" "DNS verification successful for $domain: $ip_type record is $expected_ip"
            return 0
        fi

        # Wait before next attempt
        if [[ $attempt -lt $max_attempts ]]; then
            sleep 3
        fi

        ((attempt++))
    done

    log_message "ERROR" "DNS verification failed for $domain: expected $ip_type $expected_ip, but got '$resolved_ip'"
    return 1
}

# Function to update DNS address via IPv64.net API
update_dns_record() {
    local ip="$1"
    local domain="$2"
    local ip_type="$3"  # "A" for IPv4, "AAAA" for IPv6
    local api_key="$4"  # Domain-specific API key
    local other_ip="$5" # Optional: the other IP address (IPv6 when updating IPv4, or vice versa)

    log_message "INFO" "Updating DNS records for $domain (IPv4: $ip, IPv6: $other_ip)"

    # Try the official IPv64.net API formats
    # Format 1: API key in URL
    log_message "DEBUG" "Trying API format 1: key in URL"

    local url
    if [[ "$ip_type" == "A" ]]; then
        url="https://ipv64.net/nic/update?key=${api_key}&domain=${domain}&ip=${ip}"
        # Add IPv6 address if available
        if [[ -n "$other_ip" ]]; then
            url="${url}&ip6=${other_ip}"
        fi
    else
        url="https://ipv64.net/nic/update?key=${api_key}&domain=${domain}&ip6=${ip}"
        # Add IPv4 address if available
        if [[ -n "$other_ip" ]]; then
            url="${url}&ip=${other_ip}"
        fi
    fi

    local response=$(curl -s --connect-timeout "$API_TIMEOUT" --max-time "$((API_TIMEOUT * 2))" "$url" 2>/dev/null)

    local curl_exit_code=$?

    if [[ $curl_exit_code -ne 0 ]]; then
        log_message "DEBUG" "cURL error for format 1: $curl_exit_code"
    else
        log_message "DEBUG" "API update response for $domain (format 1): $response"

        # Check response - handle both text and JSON formats
        if [[ "$response" =~ "good" || "$response" =~ "nochg" ]]; then
            log_message "INFO" "DNS update API call for $domain successful with format 1: $response"

            # Verify by checking the IPs returned in the API response
            if command -v jq &>/dev/null && [[ "$response" =~ ^\{.*\}$ ]]; then
                local api_ipv4=$(echo "$response" | jq -r '.ip.ipv4 // empty' 2>/dev/null)
                local api_ipv6=$(echo "$response" | jq -r '.ip.ipv6 // empty' 2>/dev/null)

                if [[ "$ip_type" == "A" && -n "$api_ipv4" && "$api_ipv4" != "$ip" ]]; then
                    log_message "WARN" "API returned different IPv4: sent $ip, got $api_ipv4"
                elif [[ "$ip_type" == "AAAA" && -n "$api_ipv6" && "$api_ipv6" != "$ip" ]]; then
                    log_message "WARN" "API returned different IPv6: sent $ip, got $api_ipv6"
                else
                    log_message "DEBUG" "API response confirms IPs are stored correctly"
                fi
            fi

            # Verify the actual DNS record if verification is enabled
            if [[ "$VERIFY_DNS" == "true" || "$VERIFY_DNS" == "TRUE" || "$VERIFY_DNS" == "True" ]]; then
                if verify_dns_update "$domain" "$ip" "$ip_type"; then
                    return 0
                else
                    log_message "WARN" "DNS verification failed, but API reported success"
                    log_message "WARN" "This may be due to DNS propagation delay or external DNS servers"
                    # Trust the API response and return success
                    return 0
                fi
            else
                log_message "DEBUG" "DNS verification skipped (VERIFY_DNS=false)"
                return 0
            fi
        elif [[ "$response" =~ "\"info\":\"good\"" || "$response" =~ "\"info\":\"nochg\"" ]]; then
            log_message "INFO" "DNS update API call for $domain successful with format 1 (JSON): $response"

            # Verify by checking the IPs returned in the API response
            if command -v jq &>/dev/null; then
                local api_ipv4=$(echo "$response" | jq -r '.ip.ipv4 // empty' 2>/dev/null)
                local api_ipv6=$(echo "$response" | jq -r '.ip.ipv6 // empty' 2>/dev/null)

                if [[ "$ip_type" == "A" && -n "$api_ipv4" && "$api_ipv4" != "$ip" ]]; then
                    log_message "WARN" "API returned different IPv4: sent $ip, got $api_ipv4"
                elif [[ "$ip_type" == "AAAA" && -n "$api_ipv6" && "$api_ipv6" != "$ip" ]]; then
                    log_message "WARN" "API returned different IPv6: sent $ip, got $api_ipv6"
                else
                    log_message "DEBUG" "API response confirms IPs are stored correctly"
                fi
            fi

            # Verify the actual DNS record if verification is enabled
            if [[ "$VERIFY_DNS" == "true" || "$VERIFY_DNS" == "TRUE" || "$VERIFY_DNS" == "True" ]]; then
                if verify_dns_update "$domain" "$ip" "$ip_type"; then
                    return 0
                else
                    log_message "WARN" "DNS verification failed, but API reported success"
                    log_message "WARN" "This may be due to DNS propagation delay or external DNS servers"
                    # Trust the API response and return success
                    return 0
                fi
            else
                log_message "DEBUG" "DNS verification skipped (VERIFY_DNS=false)"
                return 0
            fi
        fi
    fi

    # Format 2: Basic Authentication
    log_message "DEBUG" "Trying API format 2: Basic Authentication"
    local auth_header=$(echo -n "none:${api_key}" | base64)

    if [[ "$ip_type" == "A" ]]; then
        url="https://ipv64.net/nic/update?domain=${domain}&ip=${ip}"
        # Add IPv6 address if available
        if [[ -n "$other_ip" ]]; then
            url="${url}&ip6=${other_ip}"
        fi
    else
        url="https://ipv64.net/nic/update?domain=${domain}&ip6=${ip}"
        # Add IPv4 address if available
        if [[ -n "$other_ip" ]]; then
            url="${url}&ip=${other_ip}"
        fi
    fi

    response=$(curl -s --connect-timeout "$API_TIMEOUT" --max-time "$((API_TIMEOUT * 2))" \
        -H "Authorization: Basic ${auth_header}" \
        "$url" 2>/dev/null)

    curl_exit_code=$?

    if [[ $curl_exit_code -ne 0 ]]; then
        log_message "DEBUG" "cURL error for format 2: $curl_exit_code"
    else
        log_message "DEBUG" "API update response for $domain (format 2): $response"

        # Check response - handle both text and JSON formats
        if [[ "$response" =~ "good" || "$response" =~ "nochg" ]]; then
            log_message "INFO" "DNS update API call for $domain successful with format 2: $response"

            # Verify by checking the IPs returned in the API response
            if command -v jq &>/dev/null && [[ "$response" =~ ^\{.*\}$ ]]; then
                local api_ipv4=$(echo "$response" | jq -r '.ip.ipv4 // empty' 2>/dev/null)
                local api_ipv6=$(echo "$response" | jq -r '.ip.ipv6 // empty' 2>/dev/null)

                if [[ "$ip_type" == "A" && -n "$api_ipv4" && "$api_ipv4" != "$ip" ]]; then
                    log_message "WARN" "API returned different IPv4: sent $ip, got $api_ipv4"
                elif [[ "$ip_type" == "AAAA" && -n "$api_ipv6" && "$api_ipv6" != "$ip" ]]; then
                    log_message "WARN" "API returned different IPv6: sent $ip, got $api_ipv6"
                else
                    log_message "DEBUG" "API response confirms IPs are stored correctly"
                fi
            fi

            # Verify the actual DNS record if verification is enabled
            if [[ "$VERIFY_DNS" == "true" || "$VERIFY_DNS" == "TRUE" || "$VERIFY_DNS" == "True" ]]; then
                if verify_dns_update "$domain" "$ip" "$ip_type"; then
                    return 0
                else
                    log_message "WARN" "DNS verification failed, but API reported success"
                    log_message "WARN" "This may be due to DNS propagation delay or external DNS servers"
                    # Trust the API response and return success
                    return 0
                fi
            else
                log_message "DEBUG" "DNS verification skipped (VERIFY_DNS=false)"
                return 0
            fi
        elif [[ "$response" =~ "\"info\":\"good\"" || "$response" =~ "\"info\":\"nochg\"" ]]; then
            log_message "INFO" "DNS update API call for $domain successful with format 2 (JSON): $response"

            # Verify by checking the IPs returned in the API response
            if command -v jq &>/dev/null; then
                local api_ipv4=$(echo "$response" | jq -r '.ip.ipv4 // empty' 2>/dev/null)
                local api_ipv6=$(echo "$response" | jq -r '.ip.ipv6 // empty' 2>/dev/null)

                if [[ "$ip_type" == "A" && -n "$api_ipv4" && "$api_ipv4" != "$ip" ]]; then
                    log_message "WARN" "API returned different IPv4: sent $ip, got $api_ipv4"
                elif [[ "$ip_type" == "AAAA" && -n "$api_ipv6" && "$api_ipv6" != "$ip" ]]; then
                    log_message "WARN" "API returned different IPv6: sent $ip, got $api_ipv6"
                else
                    log_message "DEBUG" "API response confirms IPs are stored correctly"
                fi
            fi

            # Verify the actual DNS record if verification is enabled
            if [[ "$VERIFY_DNS" == "true" || "$VERIFY_DNS" == "TRUE" || "$VERIFY_DNS" == "True" ]]; then
                if verify_dns_update "$domain" "$ip" "$ip_type"; then
                    return 0
                else
                    log_message "WARN" "DNS verification failed, but API reported success"
                    log_message "WARN" "This may be due to DNS propagation delay or external DNS servers"
                    # Trust the API response and return success
                    return 0
                fi
            else
                log_message "DEBUG" "DNS verification skipped (VERIFY_DNS=false)"
                return 0
            fi
        fi
    fi

    log_message "ERROR" "DNS update for $domain failed with all formats"
    log_message "DEBUG" "Last API response for $domain: $response"
    return 1
}

# Function to test API key
test_api_key() {
    local api_key="$1"
    local domain="$2"

    log_message "INFO" "Testing API key for $domain..."

    # Try the official IPv64.net API formats
    # Format 1: API key in URL
    log_message "DEBUG" "Trying API format 1: key in URL"
    local response=$(curl -s --connect-timeout "$API_TIMEOUT" --max-time "$((API_TIMEOUT * 2))" \
        "https://ipv64.net/nic/update?key=${api_key}&domain=${domain}&ip=1.2.3.4" 2>/dev/null)

    local curl_exit_code=$?

    if [[ $curl_exit_code -ne 0 ]]; then
        log_message "DEBUG" "cURL error for format 1: $curl_exit_code"
    else
        log_message "DEBUG" "API test response for $domain (format 1): $response"

        # Check response - handle both text and JSON formats
        if [[ "$response" =~ "good" || "$response" =~ "nochg" ]]; then
            log_message "INFO" "API key test successful for $domain with format 1: $response"
            return 0
        elif [[ "$response" =~ "\"info\":\"good\"" || "$response" =~ "\"info\":\"nochg\"" ]]; then
            log_message "INFO" "API key test successful for $domain with format 1 (JSON): $response"
            return 0
        fi
    fi

    # Format 2: Basic Authentication
    log_message "DEBUG" "Trying API format 2: Basic Authentication"
    local auth_header=$(echo -n "none:${api_key}" | base64)
    response=$(curl -s --connect-timeout "$API_TIMEOUT" --max-time "$((API_TIMEOUT * 2))" \
        -H "Authorization: Basic ${auth_header}" \
        "https://ipv64.net/nic/update?domain=${domain}" 2>/dev/null)

    curl_exit_code=$?

    if [[ $curl_exit_code -ne 0 ]]; then
        log_message "DEBUG" "cURL error for format 2: $curl_exit_code"
    else
        log_message "DEBUG" "API test response for $domain (format 2): $response"

        # Check response - handle both text and JSON formats
        if [[ "$response" =~ "good" || "$response" =~ "nochg" ]]; then
            log_message "INFO" "API key test successful for $domain with format 2: $response"
            return 0
        elif [[ "$response" =~ "\"info\":\"good\"" || "$response" =~ "\"info\":\"nochg\"" ]]; then
            log_message "INFO" "API key test successful for $domain with format 2 (JSON): $response"
            return 0
        fi
    fi

    log_message "ERROR" "API key test failed for $domain with all formats"
    log_message "DEBUG" "Last API test response for $domain: $response"
    return 1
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

    # Skip API key testing - the first update will validate the key
    # This avoids setting IPs to dummy values during testing

    # Determine current IPv4 and IPv6 addresses once at the beginning
    local current_ipv4
    local current_ipv6
    local ipv4_success=false
    local ipv6_success=false

    # Get IPv4 address
    if current_ipv4=$(get_current_ipv4); then
        ipv4_success=true
        local saved_ipv4=$(get_saved_ip "$IPV4_FILE")
        log_message "INFO" "Current IPv4 address: $current_ipv4"

        if [[ "$current_ipv4" != "$saved_ipv4" ]]; then
            log_message "INFO" "IPv4 address has changed from saved: $saved_ipv4 -> $current_ipv4"
        else
            log_message "DEBUG" "IPv4 address unchanged from saved: $current_ipv4"
        fi
    else
        log_message "ERROR" "Could not determine current IPv4 address"
    fi

    # Get IPv6 address
    if current_ipv6=$(get_current_ipv6); then
        ipv6_success=true
        local saved_ipv6=$(get_saved_ip "$IPV6_FILE")
        log_message "INFO" "Current IPv6 address: $current_ipv6"

        if [[ "$current_ipv6" != "$saved_ipv6" ]]; then
            log_message "INFO" "IPv6 address has changed from saved: $saved_ipv6 -> $current_ipv6"
        else
            log_message "DEBUG" "IPv6 address unchanged from saved: $current_ipv6"
        fi
    else
        log_message "ERROR" "Could not determine current IPv6 address"
    fi

    # Update DNS records - one API call per domain updates both IPv4 and IPv6
    if [[ "$ipv4_success" == true || "$ipv6_success" == true ]]; then
        local all_updates_successful=true

        for i in "${!DOMAINS[@]}"; do
            local domain="${DOMAINS[i]}"
            local api_key="${API_KEYS[i]}"

            # Add delay between domains to avoid rate limiting (max 3 requests per 10 seconds)
            if [[ $i -gt 0 ]]; then
                log_message "INFO" "Waiting 5 seconds to avoid rate limiting..."
                sleep 5
            fi

            # Determine which IP to use as primary for the update
            # If both are available, use IPv4 as primary
            local update_successful=false
            if [[ "$ipv4_success" == true ]]; then
                if update_dns_record "$current_ipv4" "$domain" "A" "$api_key" "$current_ipv6"; then
                    log_message "INFO" "DNS records for $domain successfully updated"
                    update_successful=true
                fi
            elif [[ "$ipv6_success" == true ]]; then
                if update_dns_record "$current_ipv6" "$domain" "AAAA" "$api_key" ""; then
                    log_message "INFO" "DNS records for $domain successfully updated"
                    update_successful=true
                fi
            fi

            if [[ "$update_successful" == false ]]; then
                log_message "ERROR" "Error updating DNS records for $domain"
                all_updates_successful=false
            fi
        done

        # Save the new IP addresses only after all domains have been updated successfully
        if [[ "$all_updates_successful" == true ]]; then
            if [[ "$ipv4_success" == true ]]; then
                save_ip "$current_ipv4" "$IPV4_FILE"
                log_message "INFO" "IPv4 address successfully saved"
            fi
            if [[ "$ipv6_success" == true ]]; then
                save_ip "$current_ipv6" "$IPV6_FILE"
                log_message "INFO" "IPv6 address successfully saved"
            fi
        else
            log_message "ERROR" "Some updates failed, not saving new IP addresses"
        fi
    fi

    # Summary
    if [[ "$ipv4_success" == false && "$ipv6_success" == false ]]; then
        log_message "ERROR" "Neither IPv4 nor IPv6 address could be determined or updated"
    elif [[ "$ipv4_success" == false ]]; then
        log_message "WARN" "IPv4 address could not be determined, but IPv6 updates were processed"
    elif [[ "$ipv6_success" == false ]]; then
        log_message "WARN" "IPv6 address could not be determined, but IPv4 updates were processed"
    fi

    log_message "INFO" "DynDNS update script finished"
}

# Execute script
main "$@"
