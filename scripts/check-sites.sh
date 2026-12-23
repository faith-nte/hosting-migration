#!/usr/bin/env bash
# Read-only HTTP/TLS checks. Use only on sites you own or administer.
# Usage: bash scripts/check-sites.sh public example.com blog.example.com
#        bash scripts/check-sites.sh origin 192.0.2.10 example.com www.example.com
set -uo pipefail
mode=${1:-}
if [[ "$mode" != public && "$mode" != origin ]]; then
  echo "Usage: $0 public HOST... | origin IPv4 HOST..." >&2
  exit 2
fi
shift
ip=""
if [[ "$mode" == origin ]]; then
  ip=${1:-}
  [[ "$ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || { echo "Expected IPv4" >&2; exit 2; }
  shift
fi
(( $# > 0 )) || { echo "At least one hostname required" >&2; exit 2; }
status=0
probe="migration-check-$(date -u +%Y%m%dT%H%M%SZ)-$$"
for host in "$@"; do
  [[ "$host" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*[A-Za-z0-9]$ ]] || { echo "Invalid host" >&2; exit 2; }
  args=()
  if [[ "$mode" == origin ]]; then args+=(--resolve "$host:443:$ip"); fi
  if result=$(curl -sS --max-time 30 "${args[@]}" -o /dev/null \
      -w '%{http_code} | redirect=%{redirect_url} | remote=%{remote_ip} | seconds=%{time_total}' \
      "https://$host/?migration-check=$probe"); then
    printf '%s: %s\n' "$host" "$result"
    case "$result" in 2??\ \|*|301\ \|*|302\ \|*|307\ \|*|308\ \|*) ;; *) status=1;; esac
  else
    printf '%s: connection/TLS failure\n' "$host" >&2
    status=1
  fi
done
echo "Probe ID: $probe (correlate with the new origin's access logs)"
echo "Inspect redirects and test functionality separately; no automatic redirects are followed."
exit "$status"
