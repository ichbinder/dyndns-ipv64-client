# systemd Setup Guide for IPv64.net DynDNS Client

This guide explains how to set up the DynDNS client as a systemd service with a timer that runs every 10 minutes.

## Why systemd?

systemd offers several advantages over cron:
- Better logging integration with `journalctl`
- Automatic retry on failure
- Dependencies management (e.g., wait for network)
- Runs even when user is not logged in (with lingering enabled)
- Easy to monitor and control with `systemctl`

## Prerequisites

- systemd (available on most modern Linux distributions)
- Configured `.env` file (see QUICKSTART.md)

## Quick Installation

Run the installation script from the repository directory:

```bash
./install_systemd.sh
```

The script will:
1. Detect your installation directory automatically
2. Create systemd service and timer files with correct paths
3. Enable and start the timer
4. Enable lingering (so the timer runs even when you're not logged in)
5. Test the service

## Manual Installation

If you prefer to install manually or the automatic script doesn't work:

### 1. Create systemd user directory

```bash
mkdir -p ~/.config/systemd/user
```

### 2. Create the service file

Create `~/.config/systemd/user/dyndns-ipv64.service`:

```ini
[Unit]
Description=IPv64.net DynDNS Update Service
Documentation=https://github.com/jschattka/dyndns-ipv64-client
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
User=YOUR_USERNAME
WorkingDirectory=/full/path/to/dyndns-ipv64-client
ExecStart=/full/path/to/dyndns-ipv64-client/dyndns_update.sh
StandardOutput=journal
StandardError=journal

# Security settings
PrivateTmp=yes
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=read-only
ReadWritePaths=/full/path/to/dyndns-ipv64-client

[Install]
WantedBy=default.target
```

Replace:
- `YOUR_USERNAME` with your username
- `/full/path/to/dyndns-ipv64-client` with the actual path to the repository

### 3. Copy the timer file

```bash
cp dyndns-ipv64.timer ~/.config/systemd/user/
```

### 4. Reload systemd and enable the timer

```bash
# Reload systemd daemon
systemctl --user daemon-reload

# Enable the timer (start automatically on boot)
systemctl --user enable dyndns-ipv64.timer

# Start the timer now
systemctl --user start dyndns-ipv64.timer

# Enable lingering (so the timer runs even when you're not logged in)
sudo loginctl enable-linger $USER
```

### 5. Verify the installation

```bash
# Check timer status
systemctl --user status dyndns-ipv64.timer

# List next scheduled run
systemctl --user list-timers dyndns-ipv64.timer

# Test the service manually
systemctl --user start dyndns-ipv64.service

# Check the logs
journalctl --user -u dyndns-ipv64.service -n 50
```

## Timer Configuration

The timer is configured in `dyndns-ipv64.timer` and runs every 10 minutes:

```ini
[Timer]
# Run 1 minute after boot
OnBootSec=1min
# Run every 10 minutes
OnUnitActiveSec=10min
# If the system was off when the timer should have run, run it on next boot
Persistent=true
```

### Changing the Interval

To change the interval, edit `~/.config/systemd/user/dyndns-ipv64.timer`:

- **Every 5 minutes:** `OnUnitActiveSec=5min`
- **Every 15 minutes:** `OnUnitActiveSec=15min`
- **Every hour:** `OnUnitActiveSec=1h`

After changing the timer, reload systemd:

```bash
systemctl --user daemon-reload
systemctl --user restart dyndns-ipv64.timer
```

## Useful Commands

### Status and Monitoring

```bash
# Check timer status
systemctl --user status dyndns-ipv64.timer

# Check service status
systemctl --user status dyndns-ipv64.service

# List all timers
systemctl --user list-timers

# View logs (live)
journalctl --user -u dyndns-ipv64.service -f

# View last 50 log entries
journalctl --user -u dyndns-ipv64.service -n 50

# View logs since today
journalctl --user -u dyndns-ipv64.service --since today
```

### Control

```bash
# Start timer
systemctl --user start dyndns-ipv64.timer

# Stop timer
systemctl --user stop dyndns-ipv64.timer

# Restart timer
systemctl --user restart dyndns-ipv64.timer

# Enable timer (autostart on boot)
systemctl --user enable dyndns-ipv64.timer

# Disable timer (no autostart)
systemctl --user disable dyndns-ipv64.timer

# Run service manually (one-time)
systemctl --user start dyndns-ipv64.service
```

## Troubleshooting

### Timer not running

Check if the timer is active:
```bash
systemctl --user is-active dyndns-ipv64.timer
```

If not, start it:
```bash
systemctl --user start dyndns-ipv64.timer
```

### Timer stops when logging out

Enable lingering for your user:
```bash
sudo loginctl enable-linger $USER
```

Verify lingering is enabled:
```bash
loginctl show-user $USER | grep Linger
```

### Service fails to start

Check the logs for error messages:
```bash
journalctl --user -u dyndns-ipv64.service -n 50
```

Common issues:
- **Permission denied:** Make sure `dyndns_update.sh` is executable: `chmod +x dyndns_update.sh`
- **Configuration error:** Check your `.env` file for correct API keys and domains
- **Network issues:** Make sure the system has internet access

### View detailed systemd configuration

```bash
systemctl --user show dyndns-ipv64.service
systemctl --user show dyndns-ipv64.timer
```

## Uninstallation

To remove the systemd service and timer:

```bash
# Stop and disable the timer
systemctl --user stop dyndns-ipv64.timer
systemctl --user disable dyndns-ipv64.timer

# Remove the files
rm ~/.config/systemd/user/dyndns-ipv64.service
rm ~/.config/systemd/user/dyndns-ipv64.timer

# Reload systemd
systemctl --user daemon-reload

# Optional: Disable lingering
sudo loginctl disable-linger $USER
```

## Comparison: systemd vs cron

| Feature | systemd | cron |
|---------|---------|------|
| **Logging** | Integrated with journalctl | Separate log file |
| **Retry on failure** | Yes | No |
| **Network dependency** | Yes | No |
| **Monitor status** | `systemctl status` | Manual |
| **Run when logged out** | Yes (with lingering) | Yes |
| **Configuration** | Service + Timer files | Crontab entry |
| **Complexity** | Medium | Simple |

## See Also

- [README.md](../README.md) - Full documentation
- [QUICKSTART.md](QUICKSTART.md) - Quick start guide
- [systemd timer documentation](https://www.freedesktop.org/software/systemd/man/systemd.timer.html)
