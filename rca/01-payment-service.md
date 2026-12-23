# RCA #1 · payment-service will not start
Lab date: 2026-12-23 (times below are lab clock, UTC)

1. What broke: payment-service exited immediately at 05:31:24 (status=1/FAILURE, 2 ms) and stayed down because the unit has Restart=no. Settlements queued behind it. After it was back up, the ledger (/var/lib/payment-service/ledger.db) was reported empty even though the gateway showed settlements going through.

2. How I found it:
   - systemctl status payment-service --no-pager -> failed, exit status 1 (not 203/EXEC, so the program launched and failed itself); the message was cut off.
   - journalctl -u payment-service -n 100 --no-pager -> "/etc/payment-service/gateway.key: Permission denied", the path the handover didn't include.
   - systemctl cat payment-service -> runs as User=paysvc, Restart=no, enabled.
   - grep -i -r ledger /etc/payment-service/ -> ledger = /var/lib/payment-service/ledger.db

3. Root cause: the service user paysvc could not read /etc/payment-service/gateway.key. [Original owner/mode: <fill in if known, otherwise "not captured before the fix">.] Ledger: [<cause, or "not isolated; ledger.db is now owned by paysvc and is being written">]. Why the permissions changed with nothing deployed: [not determined].

4. The fix: chown -R paysvc:paysvc on /var/lib/payment-service, /var/log/payment-service and /etc/payment-service; chmod 0750 on /var/lib/payment-service and 0640 on ledger.db; systemctl daemon-reload and enable --now. I also ran chmod 0755 on the binary and setcap on it; the evidence doesn't show they were needed [setcap removed: yes/no].
   Proof: systemctl status shows active (running); is-enabled = enabled; is-active = active; no new "Permission denied" in the journal; ledger.db is paysvc:paysvc -rw-r----- and was modified at 05:48:47, after the 05:40:52 start [still advancing: confirmed at <time>]. Not tested with a reboot.

5. Prevent it:
   - Add to health.sh: `systemctl is-active payment-service` and a ledger freshness check (age of ledger.db via stat -c %Y, warn if older than N minutes). The ledger problem went unnoticed all night because nothing watched the file.
   - After any change to /etc/payment-service, run `sudo -u paysvc test -r /etc/payment-service/gateway.key` to prove the service user can read its key.
   - Read the full journal line, not systemctl status, which truncates long messages.
