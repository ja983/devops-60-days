# Day 01 · Meet the server
- Did: checked the OS and kernel (os-release, uname -r), whoami/id, shell and PATH, renamed the host to throne-01, who, uptime, created /srv/first-server/READY with chmod 0755/0644
- Learned: a hostname lives in two places (kernel and /etc/hostname); on a directory the x bit means "enter", not "run"

# Day 02 · Find your way around
- Did: pwd, ls, ls -a, ls -l, ls -lh, cd with absolute (/etc), relative (..) and ~ paths, listed /, /etc and /var/log, built /srv/tour/reports/2026 with mkdir -p and wrote notes.txt, read /proc/uptime and /proc/cpuinfo
- Learned: /etc holds config and /var/log holds logs; dotfiles are hidden by naming convention, not security; /proc files have size 0 because the kernel generates them when read

# Day 03 · Files and directories
- Did: touch, mkdir -p, cp -a, mv (rename and move), rm -- on a dash-named file, quoting a filename with a space, ln and ln -s, shell wildcards with echo
- Broke: rm -report.txt failing with an invalid option error
- Learned: the shell expands * before the command runs, and a hard link shares an inode while a symlink is a separate file holding a path

# Day 04 · Read what you did not write
- Did: cat, head, tail, wc -l, sed -n on a 50,000-line log; tail -f on a live log; svclog --help and man svclog; man 5 svclog.conf; apropos
- Learned: tail -f follows a live log; --help gives options but man gives behaviour; man section 5 documents config files while section 1 documents commands
  
# Day 05 · Edit without breaking
- Did: backed up with cp -a, edited worker.conf in vi (changed a value, deleted a section), ran :%s/old/new/g across an allowlist, fixed YAML indentation with :set list, ran worker-check and checked $?, removed a stale .swp file
- Broke: leaving off the g flag so lines were left unchanged, tabs in the YAML
- Learned: always diff against the backup; :%s needs the g flag to replace every match on a line; YAML needs spaces, not tabs

# Day 06 · Users and permissions
- Did: set umask 027 and checked file and directory modes with stat, chmod ug+x on a script, chown and chgrp, setgid on a shared directory, sticky bit on a drop box, traced a Permission denied to a parent directory, made umask permanent in /etc/profile.d
- Broke: a umask that didn't apply because I set it in a different shell
- Learned: deleting a file needs write on the directory, not the file; a directory needs x to be entered, on every parent in the path

# Day 07 · Processes
- Did: ps -eo and ps -ef, pgrep -a, read /proc/<PID>/status and cmdline, nohup so a job outlived its shell, pkill, kill -9 on a process that ignored TERM, ss -lptn to find the owner of port 8080, renice
- Broke: kill not stopping the process on 8080 because it was ignoring TERM
- Learned: pkill exiting 0 only means the signal was delivered; a process can ignore SIGTERM, only SIGKILL can't be ignored

# Day 08 · Logs are answers
- Did: ls -lt /var/log, journalctl -u -b -p err, made the journal persistent with a drop-in, forced a logrotate, merged three logs with awk, sed and sort, tail -f, zgrep across rotated files
- Learned: grep on the live log misses everything rotated out, so use zgrep on log*; the journal is in memory unless /var/log/journal exists

# Day 09 · Services with systemd
- Did: moved stock-sync from a shell-started process to a systemd service: wrote /etc/systemd/system/stock-sync.service, ran daemon-reload and enable --now, checked the multi-user.target.wants symlink and PPID 1 instead of rebooting, then set User, Group and WorkingDirectory, and changed Restart to always
- Broke: the first unit used User=stock-sync, but the real service account was stocksvc, so the service died with status=217/USER. After fixing that it failed with 200/CHDIR (couldn't enter /var/lib/stock-sync). I also hit "ps: list of process IDs must follow -p" because pgrep returned nothing and $PID was empty, and "systemctl show -p" failed because -p needs a property name.
- Learned: exit status 217/USER means systemd can't resolve the User= name, so check the real account with id or getent passwd before guessing; 200/CHDIR means the working directory can't be entered; Restart=always revives the service after any exit but a deliberate systemctl stop still stops it; an empty $PID makes ps fail, so check what pgrep returned first

# Day 10 · Disk full at 3 AM
- Did: lsblk and df -h, du -sh | sort -h to find the biggest directory, df -i to find out of inodes, find -delete on empty placeholder files, found a deleted-but-open file through /proc/<pid>/fd, restarted the holder to free the space, added a loop mount to /etc/fstab and checked it with mount --fake -a
- Broke: touch failing with "No space left" while df -h said 4% used
- Learned: a filesystem has two budgets, blocks and inodes, and df -h only shows one; deleted files keep their space until the last process closes them

# Day 11 · Packages and SSH keys
- Did: installed and removed tree with apt; generated an ed25519 key and logged in with it
- Broke: set authorized_keys to 666 and SSH ignored my key
- Learned: SSH refuses keys with lose permissions; ssh -v and journalctl show why

# Day 12 · Bash basics
- Did: fixed beacon-count with set -euo pipefail so it fails loudly; added flags to beacon-report
- Broke: beacon-count printed total=0 and exited 0 on a missing file, so cron would have recorded a clean run
- Learned: a script must exit non-zero and print to stderr when it fails, or cron and pipelines can't tell it broke

# Day 13 · Cron and hidden errors
- Did: scheduled health.sh with cron (every 5 min), logging output and exit code to ~/health.log
- Broke: a typo in the script path (helth.sh) failed every minute with no visible error; cron's journal only said "No MTA installed, discarding output"
- Learned: cron discards output unless I redirect it with >> file 2>&1, and its log shows a job started, not whether it worked; logging $? gave exit=127 for "command not found"

# Day 14 · Build day
- Did: shipped Project 1 (health.sh, cron, a systemd oneshot service, README, screenshot) and pushed it to GitHub over SSH
- Broke: git push README.md failed because Git read "README.md" as a remote name; then GitHub and my laptop had diverged, so I had to pull --rebase before pushing; the screenshot name didn't match the README link
- Learned: git push takes <remote> <branch>, a rebase puts local commits on top of remote ones, and a oneshot service shows inactive (dead) after success

# Day 15 · Incident day
- Did: Investigated payment-service failing to start with only "Permission denied" in its log. Read the unit file (User=paysvc, ExecStart=/usr/local/sbin/payment-service) and the config (ledger = /var/lib/payment-service/ledger.db), then checked ownership and permissions along both paths.
- Broke: <Part 1: the one cause, e.g. "<path> had <owner/mode>, so paysvc couldn't <execute/read> it">. After it started, settlements went through but the ledger stayed empty because <Part 2: e.g. "paysvc couldn't write to /var/lib/payment-service">.
- Learned: A bare "Permission denied" doesn't say which path or which user. I found out by reading the unit file and checking every path against User= with namei -l, and by fixing the smallest thing rather than reaching for chmod 777.

## Day 16 : How the internet works

**Lesson, in my words:**
- A client asks and a server answers; the roles can swap on the next call.
- A LAN is local; a WAN connects sites.
- A switch works within a network; a router connects networks.
- Data → segment (ports) → packet (IPs) → frame (MACs).

**Opening a website:**
I type a URL, and first my computer needs to find the IP address using DNS.
Then it connects to port 443 using TCP. TLS verifies the server's certificate
and sets up encryption. My browser sends an HTTP request, the server returns
a response, and the browser displays the page.

**Troubleshooting:**
Read the error, then check in order: DNS, connection, TLS, HTTP status.

## Day 17 : IP addresses and subnets

- Did: Listed addresses on three network namespaces, classified six IPs, and served a web page from 10.0.0.1:8080 to the client at 10.0.0.2.
- Learned: Private ranges are 10/8, 172.16/12 and 192.168/16; 127/8 is loopback. 172.32.0.1 is public. A server answers only on the address it is bound to.

## Day 18 : Ports and sockets

- Did: Listed listening TCP ports with `ss -ltnp` on WSL. Found port 22 held by sshd (PID 338) and systemd (PID 1). Ran a Python web server on 127.0.0.1:8080, matched its PID (3038) in ss and got 200 OK with curl. Caused "Address already in use" with a second server, stopped the first, then got curl exit code 7.
- Fix: For "Address already in use", find the owner with `sudo ss -ltnp 'sport = :8080'`, check what the process is, then stop it or use another port. (Practised causing the error; did not retry the second server.)
- Learned: sudo is needed to see processes owned by other users. 127.0.0.1 is reachable only locally, while 0.0.0.0 means all IPv4 addresses. Two servers couldn't both bind 127.0.0.1:8080. A quick connection failure is different from a timeout.

## Day 19 : DNS

- Did: Completed the DevOps Park DNS lab. Queried the lab DNS server (10.0.1.53) with `dig`: shop.lab = 10.0.2.80. www.lab is a CNAME alias of shop.lab, and the A record for shop.lab has a TTL of 300 seconds. Compared `dig` with `getent hosts` and `curl` for intranet.lab.
- Fix: intranet.lab wasn't known to DNS. I added `10.0.2.80 intranet.lab` to the client's hosts file, then `getent hosts` and `curl` (port 8080) could reach it. `dig` still returned nothing, because it asks only DNS and ignores the hosts file.
- Learned: A records map a name to an IPv4 address and CNAMEs map a name to another name. The TTL is how long a cache may keep an answer. `nsswitch.conf` has `hosts: files dns`, so the hosts file is checked first. `dig` and `getent` can disagree, which points to a hosts entry.

## Day 20 : HTTP and curl

- Did: Completed the DevOps Park HTTP lab. Sent a GET (200 OK) and a POST (201 Created) to the shop at 10.11.1.1:8080 with `curl -v` and read each line. Printed status codes with `curl -s -o /dev/null -w` for /, /old, /missing and /crash (200, 301, 404, 500). Compared a working request with /missing.
- Fix: No fault to repair. Method for an error page: read the `*` lines to see if it connected, then the `<` status line. If the same request works on one path and fails on another, the problem is the path, not DNS, the network or the server process.
- Learned: `>` lines are what curl sent, `<` lines are the server's reply, `*` lines are curl's notes. Status families: 2xx success, 3xx redirect (read `Location`), 4xx client error, 5xx server error. GET reads, POST sends data. `-d` implies POST.

## Day 21 : Status codes and headers

- Did: Solved the incident "shop pages load but every API call fails". Reproduced it from the client: `/` gave 200 but `/api/` gave 502 Bad Gateway with `Server: nginx`. Read /root/NOTES, bypassed nginx with `curl` from the proxy machine (exit code 7), checked `ss -ltnp` on the app machine (nothing listening), and confirmed with the nginx error log ("connect() failed (111: Connection refused) while connecting to upstream 10.11.6.2:9000").
- Fix: The orders API process wasn't running. I read /opt/api/start.sh and app.py first, then ran `sh /opt/api/start.sh`. `ss` showed python3 listening on 0.0.0.0:9000, and `/api/` returned 200 `api-ok`. I didn't change the nginx config. The reason it stopped is unknown, because the app's output goes to /dev/null.
- Learned: 502 means the gateway got no valid answer from the upstream (here, connection refused), while 504 means the upstream was too slow. In both, the gateway works and the fault is behind it. Bypass the gateway and test the upstream directly, then confirm in the gateway's error log. Read a start script before running it.

## Day 22 : Routing and gateways

- Did: Solved the lab "A can reach B but not C". Read A's routing table, traced the path with `traceroute -n -T -p 8080 10.0.3.10`, checked the router's routes and `ip_forward`, then fixed A's route and fetched C and B with curl.
- Fix: A's route to 10.0.3.0/24 went via 10.0.1.254, which doesn't exist. I ran `ip route replace 10.0.3.0/24 via 10.0.1.1` (the real router). C then returned `server-c ok` and B still returned 200. The change is in memory only.
- Learned: A machine sends traffic for another subnet to a gateway, so a wrong gateway means the packet never leaves. `traceroute` answering with the machine's own address and `!H` means it couldn't find the next hop locally. Check the router last, because here it was fine. Compare a working route with a failing one.

## Day 23 : Firewalls

- Did: Ran a firewall lab with a test server on 127.0.0.1:8081. Compared three failures: nothing listening (port 8082) gave a fast failure, exit 7. An iptables DROP rule gave a 5-second timeout, exit 28. An iptables REJECT rule gave a fast failure, exit 7, even though the server was still listening. Read the rule counters with `sudo iptables -L OUTPUT -n -v`.
- Learned: Refused means the host answered right away. Timed out means no reply at all, as from a DROP rule, a routing problem or a dead host. A REJECT rule can look exactly like a closed port, so check `ss -ltn` for a listener and the firewall counters. Time the failure before choosing where to look.

## Day 24 : NAT, public and private

- Did: Built a three-machine NAT lab with network namespaces: a private client (10.24.1.2), a gateway (10.24.1.1 | 203.0.113.1) and a "public" web server (203.0.113.80:8080). Before NAT, curl from the private machine timed out after 5 s (exit 28) while the server was listening. After adding `iptables -t nat -A POSTROUTING -s 10.24.1.0/24 -o d24_gwo -j MASQUERADE` on the gateway, curl returned 200 in 0.04 s and the server's log showed the client as 203.0.113.1, not 10.24.1.2.
- Fix: While building, `ip route add default via 10.24.1.1` failed with "Nexthop has invalid gateway" because the interface was still DOWN, so there was no connected route. I also found that only the first line of each pasted multi-line block ran, so I moved to single-line commands joined with `&&`. The timeout was fixed by the MASQUERADE rule. The web machine had no route back to the private subnet. Everything was removed afterwards with `ip netns del`.
- Learned: Private addresses can send out but can't receive replies from the internet. The gateway rewrites the source address (source NAT) and remembers the mapping in its connection-tracking table, so replies are translated back. The NAT rule is checked only for the first packet of a connection (1 packet, 60 bytes in the counter). A timeout with a healthy listener means a missing return path or a firewall. Inbound connections to a private server need port forwarding, which is destination NAT.

## Day 25 : Reverse proxy and load balancing

- Did: Built an nginx load balancer in net_l1_lb on 10.12.1.1:8080 in front of three backends (10.12.2.2, 10.12.3.2, 10.12.4.2). Tested each backend directly from the LB first, wrote /root/lb/nginx.conf with an `upstream` pool, `max_fails=2 fail_timeout=5s` and `proxy_next_upstream error timeout http_502 http_503 http_504`, passed `nginx -t`, started nginx and saw backend-1, 2, 3 rotate with HTTP 200. The Check, which stops a backend itself, passed.
- Fix: No fault to repair. I reviewed an AI-written plan before running it. It guessed the config path (`/etc/nginx/conf.d/...`), but the notes gave none, so I wrote my own file and used `nginx -c`. I also dropped two unneeded lines (`proxy_http_version`, `Connection ""`) and checked the heredoc kept the `$` variables intact.
- Learned: A reverse proxy hides the apps behind one address. nginx load-balances round robin by default. `max_fails` and `fail_timeout` decide when a backend counts as down, and `proxy_next_upstream` retries the next one, so one dead server doesn't show up as an error. If every upstream refuses, nginx returns 502. A quoted heredoc (`<<'EOF'`) stops the shell from expanding nginx's `$variables`. Always test each backend directly before adding the proxy.

## Day 26 : TLS and certificates

- Did: In the DevOps Park lab I read the full `curl -v https://secure.lab.test/` handshake (client hello, server hello, certificate, finished, then HTTP 200 over TLS 1.3 with TLS_AES_256_GCM_SHA384). I pulled the certificate with `openssl s_client ... | openssl x509 -noout -subject -issuer -dates -ext subjectAltName`: CN secure.lab.test, issuer Infrathrone Lab Root CA, valid 1 Jan 2020 to 1 Jan 2028, SAN DNS:secure.lab.test. I asked the same IP and port for two names and got different certificates (secure.lab.test and api.lab.test).
- Fix: No fault to repair, since the lab was read-only. My method for a certificate error: read curl's message (exit 60 means verification failed), then check the dates, the SAN against the hostname and the chain, and check my own clock first.
- Learned: A certificate carries subject, SAN, issuer and a validity window, and clients check the chain, the hostname and the dates. The expiry is `notAfter`, read with `openssl x509 -noout -enddate`, and `-checkend` makes it scriptable. SNI in the client hello lets one IP and port serve several certificates. This lab certificate has about 379 days left.

## Day 27 : Packet capture

- Did: Finished the DevOps Park lab. Read `ip addr` and `ip route` on the client (address 10.0.0.2, gateway 10.0.0.126 for 10.50.0.0/24, not the default 10.0.0.1), asked `dig @10.0.0.1 db.lab` (10.30.6.9, TTL 0), found the app port with `ss -lnt` and `nc -zv 10.0.0.1 8000-8099` (8025, 99 ports refused), then ran `tcpdump -n -i any 'tcp port 8025'` on the server. 80 packets captured, 8 connections of 10 packets each, about one per second, all from 10.0.2.196 to 10.0.2.1:8025 on interface v_batch.
- Fix: No fault to repair. Method: use the specific route, not the default; use `ss` for the listener and `nc -z` for reachability; capture with a narrow filter and read who sends the SYNs.
- Learned: `ip route` shows the most specific route wins. `dig` ignores /etc/hosts. A refused port answers fast, while a dropped one would time out. In a capture, `[S]`, `[S.]`, `[.]` is the handshake, `[P.]` carries data and `[F.]` closes. With `-i any` the output adds the interface and the In/Out direction. A server bound to 0.0.0.0 answers on every address it has.


## Day 28 : Build day, Project 2 net checks

- Did: Built `02-net-checks/netcheck.sh` step by step: a DNS check (`dig +short`), a port check (`nc -z -w 3`) and a certificate-expiry check (`openssl s_client | openssl x509 -checkend`). Each check prints OK or FAIL, and the script ends with a RESULT line and exit code 0 or 1. Wrote a README in the same style as Project 1. Proved each failure path: `no-such-name.invalid` (DNS), port 81 (port check) and a 36500 day window (certificate).
- Fix: Three slips. The shebang line was lost in a paste, so I re-added it with `sed`. A block I pasted below `exit "$FAILED"` never ran even though `bash -n` said "syntax ok", so I moved `exit` to the end. `nc -z` printed its own success line, so I redirected it to /dev/null.
- Learned: `bash -n` checks syntax, not whether code runs. A check is only trusted after I have seen it fail. The exit code (0 or 1) is what cron or a pipeline reads. `-checkend` takes seconds, so days are multiplied by 86400.


## Day 29 : Outage day, RCA #2

- Did: Fixed the DevOps Park outage "works on the server, not from anywhere else". The staff portal on net_l1_server (10.0.0.1:8080) answered locally but timed out from net_l1_client. Ran `curl`, `ss -ltnp` and `iptables -S` read-only first, then fixed it and wrote RCA #2 in `rca/02-portal-unreachable.md`.
- Fix: Two stacked faults. An INPUT rule dropped tcp 8080, so I deleted only that rule and kept the 9090 DROP. The portal was bound to 127.0.0.1 in `portal.conf`, so I changed it to 0.0.0.0 and restarted it with `start.sh`, which restarts only the portal.
- Learned: `timed out` points to a dropped packet, while `refused` means a reply came back and nothing is listening. After I removed the DROP rule the error changed from timed out to refused, which exposed the second fault. A test on loopback bypasses both the firewall and the bind address, so test from a second machine. I bound to 0.0.0.0 rather than 10.0.0.1 so localhost keeps working.
