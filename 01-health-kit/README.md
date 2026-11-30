# Server Health Kit

A small Bash script that prints a health report for a Linux server, scheduled with cron and runnable as a systemd service.

## What it reports

- CPU load (`uptime`)
- Memory (`free -h`)
- Disk usage on `/` (`df -h /`)
- Top 5 processes by CPU (`ps aux --sort=-%cpu`)

## Files

| File | Purpose |
|---|---|
| `health.sh` | The report script |
| `crontab.txt` | The cron job that runs it every 5 minutes |
| `health-kit.service` | A systemd `oneshot` unit to run it on demand |

## Run it

```bash
chmod +x health.sh
./health.sh
```

## Schedule it with cron

```
*/5 * * * * /home/jaykal/devops-60-days/01-health-kit/health.sh >> /home/jaykal/health.log 2>&1; echo "$(date) health.sh exit=$?" >> /home/jaykal/health.log
```

Output and errors go to `~/health.log`, followed by the job's exit code. Cron uses the system clock, which is UTC on my machine.

## Run it as a systemd service

```bash
sudo cp health-kit.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl start health-kit.service
journalctl -u health-kit.service -n 30 --no-pager
```

The unit uses `Type=oneshot`, so after a successful run it shows `inactive (dead)`. That is expected.

## What I learned

- Cron discards output unless it is redirected with `>> file 2>&1`. A typo in the script path failed every minute with no visible error until I added the redirect.
- Cron's own log shows that a job started, not whether it worked. Logging `$?` gave `exit=127` for "command not found" and `exit=0` for success.
- systemd captures a service's output in the journal, so the report can be read with `journalctl`.


