#!/usr/bin/env bash
## health.sh - quick server health report

echo "=== Health report: $(hostname) at $(date) ==="

echo
echo "--- CPU load ---"
uptime

echo
echo "--- Memory ---"
free -h

echo
echo "--- Disk (/) ---"
df -h /

echo
echo "--- Top 5 processes by CPU ---"
ps aux --sort=-%cpu | head -n 6
