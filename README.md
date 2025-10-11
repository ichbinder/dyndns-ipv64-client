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

### Quick Installation (Recommended)

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd dyndns-ipv64-client
   ```

2. Run the interactive setup:
   ```bash
   make install
   ```

   The setup wizard will:
   - Guide you through the configuration
   - Test your settings
   - Set up automation (systemd or cron)
   - Verify everything works

That's it! The script will now run automatically every 10 minutes.

### Manual Installation

If you prefer to configure manually:

1. Download the script files:
   ```bash
   git clone <repository-url>
   cd dyndns-ipv64-client
   ```

2. Create configuration:
   ```bash
   make config
   ```

3. Test configuration:
   ```bash
   make test
   ```

4. Set up automation:
   ```bash
   make install-systemd  # For systemd
   # or
   make install-cron     # For cron
   ```

## Quick Reference

All common tasks can be done with `make`:

```bash
make help          # Show all available commands
make install       # Interactive installation
make config        # Create/update configuration
make test          # Test configuration
make status        # Show service status
make logs          # View logs (live)
make run           # Manual update
make uninstall     # Remove automation
make clean         # Clean generated files
```

## Configuration

### Interactive Configuration (Recommended)

Run the configuration wizard:
```bash
make config
```

The wizard will guide you through:
- Adding your domains and API keys
- Configuring optional settings
- Testing the configuration

### Manual Configuration

Edit the `.env` file and enter your data:

```bash
# Your IPv64.net domains and their API keys (one per line)
# Format: DOMAIN="api_key"
DOMAIN1="domain1.ipv64.net"
API_KEY1="YOUR_API_KEY_FOR_DOMAIN1"

DOMAIN2="domain2.ipv64.net"
API_KEY2="YOUR_API_KEY_FOR_DOMAIN2"

DOMAIN3="domain3.ipv64.net"
API_KEY3="YOUR_API_KEY_FOR_DOMAIN3"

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

### Automation Options

You have two options for automating the DynDNS updates:

#### Option 1: systemd (Recommended for Linux)

systemd offers better logging, automatic retries, and easier monitoring. The timer runs every 10 minutes by default.

**Quick setup (user installation):**
```bash
make install-systemd
```

**System-wide installation (requires sudo, runs for all users):**
```bash
make install-systemd-system
```

The installation script will:
- Automatically detect your installation directory
- Configure and install the systemd service and timer
- Enable the timer to run every 10 minutes
- Test the configuration

**Installation modes:**
- **User mode** (`--user`): Runs for current user only, files in `~/.config/systemd/user/`
- **System mode** (`--system`): Runs system-wide for all users, files in `/etc/systemd/system/`

For detailed instructions, see [SYSTEMD_SETUP.md](docs/SYSTEMD_SETUP.md).

**Useful commands (user mode):**
```bash
# View logs
journalctl --user -u dyndns-ipv64.service -f

# Check timer status
systemctl --user status dyndns-ipv64.timer

# Manual run
systemctl --user start dyndns-ipv64.service

# Uninstall
make uninstall
```

**Useful commands (system mode):**
```bash
# View logs
sudo journalctl -u dyndns-ipv64.service -f

# Check timer status
sudo systemctl status dyndns-ipv64.timer

# Manual run
sudo systemctl start dyndns-ipv64.service

# Uninstall
make uninstall-system
```

#### Option 2: Cron Job

For systems without systemd or if you prefer cron:

1. Open the crontab file:
   ```bash
   crontab -e
   ```

2. Add the following line (adjust the path):
   ```bash
   */10 * * * * /full/path/to/dyndns_update.sh
   ```

3. Save and close the file

**Cron Job Examples:**

- **Every 5 minutes:**
  ```bash
  */5 * * * * /path/to/dyndns_update.sh
  ```

- **Every 10 minutes:**
  ```bash
  */10 * * * * /path/to/dyndns_update.sh
  ```

- **Every 15 minutes:**
  ```bash
  */15 * * * * /path/to/dyndns_update.sh
  ```

## File Structure

After installation, you will see the following files in the project directory:

```
dyndns-ipv64-client/
├── dyndns_update.sh              # Main script
├── .env                          # Configuration file
├── .env.example                  # Example configuration
├── Makefile                      # Make commands
├── README.md                     # This file
├── .gitignore                    # Git ignore rules
│
├── scripts/                      # Helper scripts
│   ├── setup.sh                  # Interactive setup wizard
│   ├── config.sh                 # Configuration wizard
│   ├── install_systemd.sh        # systemd installation
│   └── uninstall_systemd.sh      # systemd uninstallation
│
├── systemd/                      # systemd files
│   ├── dyndns-ipv64.service.template  # Service template
│   └── dyndns-ipv64.timer        # Timer configuration
│
├── docs/                         # Documentation
│   ├── QUICKSTART.md             # Quick start guide
│   ├── INSTALL.md                # Installation guide
│   ├── SYSTEMD_SETUP.md          # systemd documentation
│   └── CRON_SETUP.md             # Cron documentation
│
└── Generated at runtime:
    ├── current_ipv4.txt          # Current IPv4 address
    ├── current_ipv6.txt          # Current IPv6 address
    ├── dyndns.log                # Log file
    └── dyndns.lock               # Lock file (during execution)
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
