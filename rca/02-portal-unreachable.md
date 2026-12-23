
# RCA #2: Staff portal reachable on the server but not from clients

**Date:** 2026-12-23 · **Duration:** unknown start (the portal was moved the day before); fixed ~05:12-05:14 UTC · **Severity:** staff laptops could not open the portal

## Summary
The staff portal answered on the server itself but not from the client machine. Two faults stacked: a firewall rule dropped port 8080, and the portal was bound to 127.0.0.1 only. I removed the DROP rule, changed the bind address to 0.0.0.0 and restarted only the portal. The admin console on 9090 stayed blocked.

## Impact
Staff could not open `http://10.0.0.1:8080/`. The developer's local tests passed, so the fault looked absent from the server's side.

## Timeline (UTC)
| Time | Event |
|---|---|
| ~05:05 | Symptom reported: portal works on the server, not from the client |
| ~05:07 | `curl` from the client: `Connection timed out after 5002 ms` (no reply) |
| ~05:08 | `ss -ltnp`: portal listening on `127.0.0.1:8080` only. `iptables -S`: `INPUT ... --dport 8080 -j DROP` |
| ~05:12 | Deleted the 8080 DROP rule. `curl` from the client now: `Connection refused` (fast) |
| ~05:13 | Read `portal.conf` (`PORTAL_BIND=127.0.0.1`) and `start.sh`; changed the bind to `0.0.0.0` |
| ~05:14 | Restarted the portal with `start.sh`. Client `curl`: `HTTP/1.0 200 OK` (Date header 05:14:10 GMT) |
| ~05:15 | Verified 9090 still times out and 127.0.0.1:8080 still answers on the server |

## Root cause
Fault 1: an INPUT rule `-p tcp --dport 8080 -j DROP` on the server. Loopback traffic is accepted earlier by `-i lo -j ACCEPT`, so local tests bypassed it.
Fault 2: `PORTAL_BIND=127.0.0.1` in `/etc/portal/portal.conf`, so the portal listened on loopback only.
Trigger: the portal was moved onto this machine the day before.
Not proven: why the 8080 DROP rule was there. The handover notes mention only 9090 as intentionally blocked.

## Fix
1. `iptables -D INPUT -p tcp -m tcp --dport 8080 -j DROP` (only that rule; the 9090 DROP stayed)
2. `PORTAL_BIND=0.0.0.0` in `/etc/portal/portal.conf`, then `sh /opt/portal/start.sh` (restarts only staff-portal)
I chose 0.0.0.0 over 10.0.0.1 so the portal also keeps answering on 127.0.0.1 for the developer.

## What went well / what went badly
- Well: read-only checks first (`curl`, `ss`, `iptables -S`); kept 9090 blocked; restarted only the portal; the timeout-then-refused change showed there were two faults.
- Badly: "works for me" was tested on loopback, which skips both faults; the first fault hid the second.

## Action items
| Action | Type |
|---|---|
| After moving a service, test from a second machine, not only from the host itself | detect |
| Check the bind address and the firewall in the move checklist | prevent |
| Run `02-net-checks/netcheck.sh` from the client against the portal's host and port | detect |
| Find where firewall rules are loaded from; my deletion was in memory only and a reload could bring the rule back | prevent |
| Record in the handover notes which firewall rules are intentional | prevent |
