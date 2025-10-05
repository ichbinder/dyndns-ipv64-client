# Quick Start Guide for IPv64.net DynDNS Client

This guide helps you set up the DynDNS client in just a few minutes.

## 1. Configuration

Copy the example configuration file and edit it:

```bash
cp .env.example .env
nano .env
```

Replace the placeholders:
- `API_KEY=YOUR_API_KEY_HERE` → Your IPv64.net API key
- `DOMAINS=domain1.ipv64.net,domain2.ipv64.net` → Your DynDNS domains (comma-separated)

## 2. Test

Run the script manually to test the configuration:

```bash
./dyndns_update.sh
```

If everything is configured correctly, you should see output like:
```
[INFO] DynDNS update script started
[INFO] IPv4 address successfully updated
[INFO] IPv6 address successfully updated
[INFO] DynDNS update script finished
```

## 3. Set up Automation

Add the script to your cron job to run it every minute:

```bash
crontab -e
```

Add this line (adjust the path):
```bash
* * * * * /full/path/to/dyndns_update.sh
```

## 4. Verify

Check the log to ensure everything is working:

```bash
tail -f dyndns.log
```

## Done!

Your DynDNS client is now set up and will automatically update your IP addresses.

## Help with Problems

- Check the [README.md](README.md) for detailed instructions
- Consult the [CRON_SETUP.md](CRON_SETUP.md) for cron job issues
- Set `LOG_LEVEL=DEBUG` in the `.env` file for detailed logs
