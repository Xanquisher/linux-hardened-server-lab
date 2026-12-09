#!/usr/bin/env bash
# Module 0 checks. Run on srv1 as root: sudo bash verify.sh
pass=0; fail=0
check() {  # check "description" command...
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "PASS  $desc"; pass=$((pass+1))
  else echo "FAIL  $desc"; fail=$((fail+1)); fi
}

check "running Ubuntu 24.04"            grep -q 'VERSION_ID="24.04"' /etc/os-release
check "hostname is srv1"                test "$(hostname)" = "srv1"
check "systemd is PID 1"                test "$(ps -p 1 -o comm=)" = "systemd"
check "host-only IP 192.168.56.11 set"  bash -c "ip -4 addr | grep -q 192.168.56.11"
check "can reach cl1 (192.168.56.12)"   ping -c1 -W2 192.168.56.12
check "internet name resolution works"  getent hosts archive.ubuntu.com
check "tree and jq installed"           bash -c "command -v tree && command -v jq"

echo; echo "Result: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
