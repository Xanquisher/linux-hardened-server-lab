#!/usr/bin/env bash
# healthcheck.sh: one-screen health report for a server. Exit code 0 = healthy, 1 = something needs attention.
# Usage: healthcheck.sh [service ...]     (default services: ssh chrony)
set -u
services=("${@:-ssh chrony}")
[ $# -gt 0 ] && services=("$@") || services=(ssh chrony)
problems=0
say() { printf '%-6s %s\n' "$1" "$2"; }

for s in "${services[@]}"; do
  if systemctl is-active --quiet "$s"; then say OK "service $s is active"; else say FAIL "service $s is NOT active"; problems=$((problems+1)); fi
done

# disk: warn at 80%, fail at 90%
while read -r pct mount; do
  p=${pct%\%}
  if   [ "$p" -ge 90 ]; then say FAIL "disk $mount is ${p}% full"; problems=$((problems+1))
  elif [ "$p" -ge 80 ]; then say WARN "disk $mount is ${p}% full"
  else say OK "disk $mount ${p}%"; fi
done < <(df -P -x tmpfs -x devtmpfs -x squashfs -x overlay | awk 'NR>1 {print $5, $6}')

# load average vs CPU count
load=$(cut -d' ' -f1 /proc/loadavg); cpus=$(nproc)
if awk -v l="$load" -v c="$cpus" 'BEGIN{exit !(l > c*2)}'; then say FAIL "load $load on $cpus CPU(s)"; problems=$((problems+1)); else say OK "load $load on $cpus CPU(s)"; fi

# memory
avail=$(awk '/MemAvailable/ {printf "%d", $2/1024}' /proc/meminfo)
if [ "$avail" -lt 100 ]; then say FAIL "only ${avail} MB memory available"; problems=$((problems+1)); else say OK "${avail} MB memory available"; fi

# failed systemd units
failed=$(systemctl --failed --no-legend | wc -l)
if [ "$failed" -gt 0 ]; then say FAIL "$failed failed systemd unit(s)"; problems=$((problems+1)); else say OK "no failed systemd units"; fi

[ "$problems" -eq 0 ] && { echo "HEALTHY"; exit 0; } || { echo "$problems PROBLEM(S)"; exit 1; }
