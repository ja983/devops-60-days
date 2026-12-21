#!/usr/bin/env bash
## netcheck.sh - DNS, port and certificate checks for one host
## Usage: ./netcheck.sh [host] [port] [warn_days]   (defaults: example.com 443 14)

HOST="${1:-example.com}"
FAILED=0

echo "=== Net checks: $HOST at $(date) ==="

echo
echo "--- DNS ---"
IPS=$(dig +short +time=2 +tries=1 "$HOST" A | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$')
if [ -n "$IPS" ]; then
  echo "OK   $HOST resolves to: $(echo "$IPS" | tr '\n' ' ')"
else
  echo "FAIL $HOST does not resolve"
  FAILED=1
fi


echo
echo "--- Port ---"
PORT="${2:-443}"
if nc -z -w 3 "$HOST" "$PORT" >/dev/null 2>&1; then
  echo "OK   $HOST:$PORT is open"
else
  echo "FAIL $HOST:$PORT is closed or unreachable"
  FAILED=1
fi


echo
echo "--- Certificate ---"
DAYS="${3:-14}"
CERT=$(echo | openssl s_client -connect "$HOST:$PORT" -servername "$HOST" 2>/dev/null | openssl x509 2>/dev/null)
if [ -z "$CERT" ]; then
  echo "FAIL no certificate could be read from $HOST:$PORT"
  FAILED=1
elif echo "$CERT" | openssl x509 -noout -checkend $((DAYS * 86400)) >/dev/null; then
  echo "OK   certificate valid for at least $DAYS more days ($(echo "$CERT" | openssl x509 -noout -enddate))"
else
  echo "FAIL certificate expires within $DAYS days ($(echo "$CERT" | openssl x509 -noout -enddate))"
  FAILED=1
fi


echo
if [ "$FAILED" -eq 0 ]; then
  echo "RESULT: all checks passed"
else
  echo "RESULT: one or more checks FAILED"
fi

exit "$FAILED"
