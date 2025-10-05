# IPv64.net DynDNS Client

A Bash script for automatically updating IPv4 and IPv6 DNS records at IPv64.net.

## Features

- Supports both IPv4 and IPv6 addresses
- Automatic IP change detection
- API calls only when changes are detected
- Lock mechanism to prevent parallel executions
- Detailed logging of all actions
- Configuration via separate .env file
- Suitable for cron job automation

## Prerequisites

- Bash shell
- curl
- IPv64.net account with API key

## Installation

1. Download the script files:
   ```bash
   git clone <repository-url>
   cd dyndns-ipv64-client
   ```

2. Make the script executable:
   ```bash
   chmod +x dyndns_update.sh
   ```

3. Copy the example configuration file:
   ```bash
   cp .env.example .env
   ```

4. Configure your data in the `.env` file:
   ```bash
   nano .env
   ```

## Configuration

Edit the `.env` file and enter your data:

```bash
# Your IPv64.net API key
API_KEY=YOUR_API_KEY_HERE

# Your domains to be updated (comma-separated)
DOMAINS=domain1.ipv64.net,domain2.ipv64.net,domain3.ipv64.net

# Optional: Timeout for API requests (in seconds)
API_TIMEOUT=10

# Optional: Log level (DEBUG, INFO, WARN, ERROR)
LOG_LEVEL=INFO
```

### Where to find your API key?

1. Log in to your IPv64.net account
2. Navigate to the DynDNS section
3. Copy your API key

## Usage

### Manual Execution

Run the script manually to update your DNS records:

```bash
./dyndns_update.sh
```

### Automation with Cron Job

To run the script every minute (recommended for DynDNS):

1. Open the crontab file:
   ```bash
   crontab -e
   ```

2. Add the following line (adjust the path):
   ```bash
   * * * * * /full/path/to/dyndns_update.sh
   ```

3. Save and close the file

#### Cron Job Examples

- **Every minute (recommended):**
  ```bash
  * * * * * /path/to/dyndns_update.sh
  ```

- **Every 5 minutes:**
  ```bash
  */5 * * * * /path/to/dyndns_update.sh
  ```

- **Every 10 minutes:**
  ```bash
  */10 * * * * /path/to/dyndns_update.sh
  ```

## File Structure

After installation, you will see the following files in the script directory:

```
dyndns-ipv64-client/
├── dyndns_update.sh          # Main script
├── .env                      # Configuration file
├── current_ipv4.txt          # Current IPv4 address (will be created)
├── current_ipv6.txt          # Current IPv6 address (will be created)
├── dyndns.log                # Log file (will be created)
├── dyndns.lock               # Lock file (created during execution)
└── README.md                 # This file
```

## Logging

The script logs all actions to the `dyndns.log` file. You can adjust the log level in the `.env` file:

- `DEBUG`: Detailed information for troubleshooting
- `INFO`: General information (default)
- `WARN`: Warnings and errors
- `ERROR`: Errors only

### Log Examples

```
[2023-10-05 11:30:01] [INFO] DynDNS update script started
[2023-10-05 11:30:01] [DEBUG] Configuration loaded: DOMAINS=domain1.ipv64.net,domain2.ipv64.net, API_TIMEOUT=10, LOG_LEVEL=INFO
[2023-10-05 11:30:01] [DEBUG] Current IPv4 address determined: 123.45.67.89
[2023-10-05 11:30:01] [DEBUG] Current IPv6 address determined: 2001:db8::1
[2023-10-05 11:30:01] [DEBUG] IPv4 address unchanged: 123.45.67.89
[2023-10-05 11:30:01] [INFO] IPv6 address has changed: 2001:db8::2 -> 2001:db8::1
[2023-10-05 11:30:02] [INFO] Updating AAAA record for domain1.ipv64.net with 2001:db8::1
[2023-10-05 11:30:02] [INFO] DNS update for domain1.ipv64.net successful: good
[2023-10-05 11:30:02] [INFO] Updating AAAA record for domain2.ipv64.net with 2001:db8::1
[2023-10-05 11:30:03] [INFO] DNS update for domain2.ipv64.net successful: good
[2023-10-05 11:30:03] [INFO] IPv6 address successfully updated for all domains
[2023-10-05 11:30:03] [INFO] DynDNS update script finished
```

## Troubleshooting

### Common Issues

1. **Invalid API key**
   - Check your API key in the `.env` file
   - Make sure you're not using an API key placeholder

2. **Domain not found**
   - Verify that the domain exists in your IPv64.net account
   - Ensure the domain is correctly entered in the `.env` file

3. **No internet connection**
   - Check your internet connection
   - Make sure curl can access external services

4. **IPv6 not available**
   - Check if your system supports IPv6
   - Make sure you have an IPv6 connection to the internet

### Debugging

Set the log level to `DEBUG` in the `.env` file to get detailed information:

```bash
LOG_LEVEL=DEBUG
```

Then run the script manually and check the output:

```bash
./dyndns_update.sh
```

## Security Notes

- The `.env` file contains your API key. Treat it like a password file.
- Make sure only authorized users can access the script files.
- Regularly check the log file for suspicious activity.

## License

This project is licensed under the MIT License.

## Support

For problems or questions, please create an issue in the repository.
