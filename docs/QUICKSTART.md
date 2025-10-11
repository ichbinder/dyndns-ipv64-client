# Quick Start Guide for IPv64.net DynDNS Client

Get your DynDNS client running in just 2 minutes!

## The Easiest Way (1 Command)

```bash
make install
```

That's it! The interactive wizard will:
1. Help you configure your domains and API keys
2. Test your configuration
3. Set up automation (systemd or cron)
4. Verify everything works

Then your IP addresses will be automatically updated every 10 minutes.

## Step-by-Step Guide

If you prefer to do it step by step:

### 1. Configuration

Run the configuration wizard:

```bash
make config
```

The wizard will ask you for:
- Your IPv64.net domain(s)
- Your API key(s) for each domain
- Optional settings (or use defaults)

**Where to get your API key:**
1. Log in to https://ipv64.net
2. Go to DynDNS section
3. Copy your API key

### 2. Test

Test your configuration:

```bash
make test
```

You should see:
```
[INFO] DynDNS update script started
[INFO] IPv4 address successfully updated
[INFO] IPv6 address successfully updated
[INFO] DynDNS update script finished
```

### 3. Set up Automation

Choose one of the following:

**Option A: systemd (Recommended for Linux)**
```bash
make install-systemd
```

**Option B: Cron Job**
```bash
make install-cron
```

### 4. Verify

Check the status:
```bash
make status
```

View logs:
```bash
make logs
```

## Done!

Your DynDNS client is now running automatically!

## Useful Commands

```bash
make help          # Show all available commands
make status        # Check if automation is running
make logs          # View logs (live)
make run           # Run update manually
make config        # Change configuration
make uninstall     # Remove automation
```

## Troubleshooting

**Configuration test failed?**
- Run `make config` to fix your settings
- Make sure your API key is correct
- Check that your domain exists in IPv64.net

**Logs show errors?**
- Set `LOG_LEVEL=DEBUG` in `.env` for detailed logs
- Run `make test` to see error messages

**Need more help?**
- Check [README.md](../README.md) for detailed documentation
- Check [SYSTEMD_SETUP.md](SYSTEMD_SETUP.md) for systemd-specific help
