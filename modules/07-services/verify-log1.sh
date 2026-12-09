#!/usr/bin/env bash
# Run on log1.
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "log1 receives srv1's logs in /var/log/remote/srv1"  bash -c "grep -q 'module 7 log forwarding test' /var/log/remote/srv1/syslog.log"
check "NFS export is active"                    bash -c "exportfs -v | grep -q /exports/backups"
check "backup file landed in /exports/backups"  bash -c "ls /exports/backups/*.tgz"
check "log1 time follows srv1"                  bash -c "chronyc sources | grep -q 192.168.56.11"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
