
# Net Checks

A small Bash script that checks DNS, one TCP port and the TLS certificate expiry for a host. It prints `OK` or `FAIL` for each check and exits 0 only if all of them pass.

## What it checks

- DNS: `dig +short` returns at least one A record
- Port: `nc -z -w 3` connects within 3 seconds
- Certificate: `openssl s_client | openssl x509 -checkend` says the certificate is still valid in N days, and the expiry date is printed

## Files

| File | Purpose |
|---|---|
| `netcheck.sh` | The three checks |

## Run it

```bash
chmod +x netcheck.sh
./netcheck.sh                      # example.com, port 443, warn at 14 days
./netcheck.sh example.com 443 30   # host, port, warning window in days
```

## Exit codes

| Code | Meaning |
|---|---|
| 0 | All checks passed |
| 1 | At least one check failed |

## Example output

```
=== Net checks: example.com at Mon Dec 21 04:41:58 UTC 2026 ===

--- DNS ---
OK   example.com resolves to: 172.66.147.243 104.20.23.154

--- Port ---
OK   example.com:443 is open

--- Certificate ---
OK   certificate valid for at least 14 more days (notAfter=Feb 22 23:53:08 2027 GMT)

RESULT: all checks passed
```

## How I proved the failure path

- `./netcheck.sh no-such-name.invalid` gives `FAIL ... does not resolve` and exit 1 (`.invalid` never resolves).
- `./netcheck.sh example.com 81` gives a port `FAIL` after the 3 second timeout and exit 1.
- `./netcheck.sh example.com 443 36500` gives a certificate `FAIL` and `RESULT: one or more checks FAILED`, exit 1.

## What I learned

- `bash -n` only checks syntax. A block I pasted below the `exit` line passed `bash -n` and never ran, so I only trusted a check after I saw its output.
- A check I have never seen fail is not a check. Each one has a test that forces FAIL.
- The exit code is the interface: 0 or 1 is what cron or a pipeline reads, while the text is for people.
- `nc -z` printed its own success line on my machine, so I redirect it to `/dev/null` and print my own `OK`.
