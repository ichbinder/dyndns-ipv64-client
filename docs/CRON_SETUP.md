# Cron Job Setup for DynDNS Client

This guide explains how to set up the DynDNS update script as a cron job to automatically update your DNS records.

## Cron Job Basics

Cron is a time-based scheduling service in Unix systems that allows you to run scripts automatically at specified times. For DynDNS, frequent execution is recommended since IP addresses can change unpredictably.

## Recommended Execution Intervals

### Every Minute (recommended for DynDNS)
```bash
* * * * * /full/path/to/dyndns_update.sh
```

### Every 5 Minutes
```bash
*/5 * * * * /full/path/to/dyndns_update.sh
```

### Every 10 Minutes
```bash
*/10 * * * * /full/path/to/dyndns_update.sh
```

## Step-by-Step Guide

### 1. Determine Script Path

First, determine the full path to your script:

```bash
pwd
```

Example: `/home/user/dyndns-ipv64-client/dyndns_update.sh`

### 2. Open Crontab Editor

Open your crontab file with the following command:

```bash
crontab -e
```

The first time, you may be prompted to choose a text editor. Choose the editor you're comfortable with (e.g., nano, vim).

### 3. Add Cron Job

Add a line at the end of the file for your cron job:

```bash
* * * * * /home/user/dyndns-ipv64-client/dyndns_update.sh
```

### 4. Save and Exit

- For nano: Ctrl+X, then Y, then Enter
- For vim: Esc, then `:wq`, then Enter

### 5. Verify

Check if the cron job was set up correctly:

```bash
crontab -l
```

## Cron Job Examples for Different Use Cases

### 1. Standard DynDNS (every minute)
```bash
# DynDNS update every minute
* * * * * /home/user/dyndns-ipv64-client/dyndns_update.sh
```

### 2. With Custom Log
```bash
# DynDNS update every minute with output redirection
* * * * * /home/user/dyndns-ipv64-client/dyndns_update.sh >> /home/user/dyndns-ipv64-client/cron.log 2>&1
```

### 3. Weekdays Only (Monday-Friday)
```bash
# DynDNS update weekdays every minute
* * * * 1-5 /home/user/dyndns-ipv64-client/dyndns_update.sh
```

### 4. Specific Hours Only
```bash
# DynDNS update every minute between 8:00 AM and 6:00 PM
* 8-18 * * * /home/user/dyndns-ipv64-client/dyndns_update.sh
```

## Cron Syntax Explained

The cron syntax consists of 5 fields:

```
┌───────────── Minute (0 - 59)
│ ┌─────────── Hour (0 - 23)
│ │ ┌───────── Day of month (1 - 31)
│ │ │ ┌─────── Month (1 - 12)
│ │ │ │ ┌───── Day of week (0 - 6) (Sunday = 0)
│ │ │ │ │
* * * * *  /path/to/command
```

## Common Issues and Solutions

### 1. Path Issues

Cron jobs often use a different PATH environment variable than interactive shells. Therefore, always use full paths:

```bash
* * * * * /full/path/to/dyndns_update.sh
```

### 2. Permission Issues

Make sure the script is executable:

```bash
chmod +x /path/to/dyndns_update.sh
```

### 3. Environment Variables

Cron jobs have a limited environment. If the script needs specific environment variables, you can set them in the cron job:

```bash
* * * * * /bin/bash -c 'source ~/.profile && /path/to/dyndns_update.sh'
```

### 4. Debugging Cron Jobs

To debug a cron job, redirect the output to a log file:

```bash
* * * * * /path/to/dyndns_update.sh >> /path/to/debug.log 2>&1
```

## Cron Job Management

### View current cron jobs
```bash
crontab -l
```

### Edit cron job
```bash
crontab -e
```

### Delete all cron jobs
```bash
crontab -r
```

### Import cron job from file
```bash
crontab my_crontab_file
```

## Verifying Execution

To check if your cron job is running correctly:

1. Check the script's log file:
   ```bash
   tail -f /path/to/dyndns.log
   ```

2. Check the system cron logs:
   ```bash
   # On Debian/Ubuntu
   grep CRON /var/log/syslog
   
   # On CentOS/RHEL
   grep CRON /var/log/cron
   ```

3. Temporarily add output redirection to detect errors:
   ```bash
   * * * * * /path/to/dyndns_update.sh >> /path/to/cron_debug.log 2>&1
   ```

## Recommendations

1. **Test manually first**: Run the script manually before setting it up as a cron job.

2. **Use absolute paths**: Avoid relative paths in cron jobs.

3. **Monitor log files**: Regularly check the script's and cron's log files.

4. **Don't run too frequently**: For DynDNS, once per minute is sufficient. More frequent executions unnecessarily burden the server.

5. **Backup your crontab**: Create a backup of your cron jobs:
   ```bash
   crontab -l > my_crontab_backup.txt
   ```

## Automation of Setup

For advanced users, you can add the cron job directly via command:

```bash
# Add cron job to crontab
(crontab -l 2>/dev/null; echo "* * * * * /path/to/dyndns_update.sh") | crontab -

# Verify
crontab -l
