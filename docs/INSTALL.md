# Installation Guide - IPv64.net DynDNS Client

Complete installation guide for all methods.

## Table of Contents

- [Quick Installation (Makefile)](#quick-installation-makefile)
- [Manual Installation](#manual-installation)
- [systemd Installation](#systemd-installation)
- [Cron Installation](#cron-installation)
- [Makefile Commands Reference](#makefile-commands-reference)

---

## Quick Installation (Makefile)

**Recommended for most users.** Uses interactive wizards to guide you through the setup.

### Prerequisites

- Git
- Bash
- curl
- make (usually pre-installed on Linux/macOS)
- systemd (for systemd installation) or cron

### Steps

1. **Clone the repository:**
   ```bash
   git clone <repository-url>
   cd dyndns-ipv64-client
   ```

2. **Run interactive installation:**
   ```bash
   make install
   ```

3. **Done!** The wizard will handle everything:
   - Configuration
   - Testing
   - Automation setup
   - Verification

### Available Make Commands

```bash
make help          # Show all available commands
make install       # Interactive installation wizard
make config        # Create/update configuration
make test          # Test current configuration
make status        # Show service/timer status
make logs          # View logs (live)
make run           # Run update manually
make uninstall     # Remove automation
make clean         # Remove generated files
```

---

## Manual Installation

For users who prefer manual control over each step.

### 1. Clone Repository

```bash
git clone <repository-url>
cd dyndns-ipv64-client
```

### 2. Create Configuration File

**Option A: Using the wizard (recommended)**
```bash
make config
```

**Option B: Manual creation**
```bash
cp .env.example .env
nano .env
```

Edit the file with your domains and API keys:
```bash
DOMAIN1="yourdomain.ipv64.net"
API_KEY1="your_api_key_here"

DOMAIN2="anotherdomain.ipv64.net"
API_KEY2="another_api_key_here"

# Optional settings
API_TIMEOUT=10
LOG_LEVEL=INFO
IPV4_PROVIDER=ifconfig.co
IPV6_PROVIDER=ifconfig.co
VERIFY_DNS=true
```

### 3. Make Script Executable

```bash
chmod +x dyndns_update.sh
```

### 4. Test Configuration

```bash
make test
# or
./dyndns_update.sh
```

### 5. Set Up Automation

Choose one:
- [systemd Installation](#systemd-installation) (recommended for Linux)
- [Cron Installation](#cron-installation) (traditional method)

---

## systemd Installation

Recommended for modern Linux systems. Provides better logging, automatic retries, and easy monitoring.

### Automatic Installation

```bash
make install-systemd
```

### Manual Installation

1. **Ensure configuration is ready:**
   ```bash
   make test
   ```

2. **Run installation script:**
   ```bash
   chmod +x install_systemd.sh
   ./install_systemd.sh
   ```

3. **Verify installation:**
   ```bash
   systemctl --user status dyndns-ipv64.timer
   ```

### What It Does

- Creates systemd service file in `~/.config/systemd/user/`
- Creates systemd timer file (runs every 10 minutes)
- Enables and starts the timer
- Enables lingering (runs even when you're not logged in)
- Tests the service

### Configuration Files Created

- `~/.config/systemd/user/dyndns-ipv64.service`
- `~/.config/systemd/user/dyndns-ipv64.timer`

### Useful systemd Commands

```bash
# Status and monitoring
systemctl --user status dyndns-ipv64.timer
systemctl --user list-timers dyndns-ipv64.timer
journalctl --user -u dyndns-ipv64.service -f

# Control
systemctl --user start dyndns-ipv64.timer
systemctl --user stop dyndns-ipv64.timer
systemctl --user restart dyndns-ipv64.timer

# Manual run
systemctl --user start dyndns-ipv64.service
```

### Uninstallation

```bash
make uninstall
# or
./uninstall_systemd.sh
```

### Troubleshooting

See [SYSTEMD_SETUP.md](SYSTEMD_SETUP.md) for detailed systemd troubleshooting.

---

## Cron Installation

Traditional method that works on all Unix-like systems.

### Automatic Installation

```bash
make install-cron
```

This will show you the crontab line to add and open your crontab editor.

### Manual Installation

1. **Ensure configuration is ready:**
   ```bash
   make test
   ```

2. **Open crontab:**
   ```bash
   crontab -e
   ```

3. **Add the following line:**
   ```bash
   */10 * * * * /full/path/to/dyndns-ipv64-client/dyndns_update.sh
   ```

   Replace `/full/path/to/dyndns-ipv64-client` with your actual installation path.

4. **Save and exit**

5. **Verify:**
   ```bash
   crontab -l | grep dyndns
   ```

### Cron Schedule Examples

```bash
# Every 5 minutes
*/5 * * * * /path/to/dyndns_update.sh

# Every 10 minutes (recommended)
*/10 * * * * /path/to/dyndns_update.sh

# Every 15 minutes
*/15 * * * * /path/to/dyndns_update.sh

# Every 30 minutes
*/30 * * * * /path/to/dyndns_update.sh

# Every hour
0 * * * * /path/to/dyndns_update.sh
```

### Viewing Logs

Cron uses the log file created by the script:
```bash
tail -f /path/to/dyndns-ipv64-client/dyndns.log
```

Or use `make logs`:
```bash
make logs
```

### Uninstallation

1. Open crontab:
   ```bash
   crontab -e
   ```

2. Remove the line containing `dyndns_update.sh`

3. Save and exit

Or use:
```bash
make uninstall
```

---

## Makefile Commands Reference

### Installation Commands

| Command | Description |
|---------|-------------|
| `make install` | Interactive installation wizard (recommended) |
| `make install-systemd` | Install with systemd automation |
| `make install-cron` | Install with cron automation |

### Configuration Commands

| Command | Description |
|---------|-------------|
| `make config` | Create or update .env configuration |
| `make test` | Test the current configuration |

### Management Commands

| Command | Description |
|---------|-------------|
| `make status` | Show service/timer status |
| `make logs` | View logs (live) |
| `make run` | Run the update script manually |

### Maintenance Commands

| Command | Description |
|---------|-------------|
| `make uninstall` | Remove systemd/cron automation |
| `make clean` | Remove generated files (logs, cache, etc.) |
| `make help` | Show all available commands |

---

## File Structure After Installation

```
dyndns-ipv64-client/
├── dyndns_update.sh              # Main script
├── .env                          # Your configuration (created during setup)
├── .env.example                  # Example configuration
│
├── Makefile                      # Make commands
├── setup.sh                      # Interactive setup wizard
├── config.sh                     # Configuration wizard
│
├── install_systemd.sh            # systemd installation script
├── uninstall_systemd.sh          # systemd uninstallation script
├── dyndns-ipv64.service.template # systemd service template
├── dyndns-ipv64.timer            # systemd timer file
│
├── README.md                     # Full documentation
├── QUICKSTART.md                 # Quick start guide
├── INSTALL.md                    # This file
├── SYSTEMD_SETUP.md              # systemd-specific documentation
│
└── Generated at runtime:
    ├── current_ipv4.txt          # Current IPv4 address
    ├── current_ipv6.txt          # Current IPv6 address
    ├── dyndns.log                # Log file
    └── dyndns.lock               # Lock file (during execution)
```

---

## Verification

### Check if everything is working

**For systemd:**
```bash
make status
make logs
```

**For cron:**
```bash
make status
tail -f dyndns.log
```

### Expected Output

You should see in the logs:
```
[INFO] DynDNS update script started
[INFO] Current IPv4 address: xxx.xxx.xxx.xxx
[INFO] Current IPv6 address: xxxx:xxxx:xxxx:xxxx:xxxx:xxxx:xxxx:xxxx
[INFO] DNS records for yourdomain.ipv64.net successfully updated
[INFO] DynDNS update script finished
```

---

## Troubleshooting

### Configuration test fails

1. **Check your API key:**
   - Log in to https://ipv64.net
   - Verify your API key is correct
   - Make sure there are no extra spaces

2. **Check your domain:**
   - Verify the domain exists in your IPv64.net account
   - Make sure the domain is correctly spelled

3. **Enable debug logging:**
   - Edit `.env`
   - Set `LOG_LEVEL=DEBUG`
   - Run `make test`
   - Check the detailed output

### Automation not working

**For systemd:**
```bash
# Check if timer is active
systemctl --user is-active dyndns-ipv64.timer

# Check if lingering is enabled
loginctl show-user $USER | grep Linger

# Check logs for errors
journalctl --user -u dyndns-ipv64.service -n 50
```

**For cron:**
```bash
# Check if cron job exists
crontab -l | grep dyndns

# Check if script is executable
ls -l dyndns_update.sh

# Check system logs
grep CRON /var/log/syslog  # Ubuntu/Debian
grep CRON /var/log/cron    # CentOS/RHEL
```

### Network issues

1. **Test internet connection:**
   ```bash
   curl -4 ifconfig.co
   curl -6 ifconfig.co
   ```

2. **Test IPv64.net API:**
   ```bash
   curl "https://ipv64.net/nic/update?key=YOUR_API_KEY&domain=yourdomain.ipv64.net"
   ```

### Permission issues

```bash
# Make sure script is executable
chmod +x dyndns_update.sh

# Make sure you own the files
ls -la
```

---

## Getting Help

1. **Enable debug logging:**
   - Set `LOG_LEVEL=DEBUG` in `.env`
   - Run `make test`

2. **Check documentation:**
   - [README.md](../README.md) - Full documentation
   - [SYSTEMD_SETUP.md](SYSTEMD_SETUP.md) - systemd-specific help
   - [QUICKSTART.md](QUICKSTART.md) - Quick start guide

3. **View logs:**
   - systemd: `make logs` or `journalctl --user -u dyndns-ipv64.service -f`
   - cron: `make logs` or `tail -f dyndns.log`

4. **Test manually:**
   - Run `make test` or `./dyndns_update.sh`
   - Check error messages

5. **Create an issue:**
   - If you found a bug, create an issue in the repository
   - Include logs and error messages
