#!/usr/bin/env bash
# Run every module's verify script on the right machine and print a summary table.
cd "$(dirname "$0")/.."
M=/vagrant/modules
total_fail=0
v() {  # v "label" vm "command"
  local out; out=$(vagrant ssh "$2" -c "$3" 2>/dev/null | tr -d '\r')
  local line; line=$(echo "$out" | grep -E '^Result:' | tail -1)
  [ -z "$line" ] && line="Result: NO OUTPUT (script did not run)"
  printf '%-34s %-5s %s\n' "$1" "$2" "$line"
  echo "$line" | grep -q ' 0 failed' || { total_fail=$((total_fail+1)); echo "$out" | grep FAIL | sed 's/^/      /'; }
}
v "00 lab and boot"            srv1 "sudo bash $M/00-lab-and-boot/verify.sh"
v "01 files and shell"         srv1 "sudo bash $M/01-files-and-shell/verify.sh"
v "02 users and access"        srv1 "sudo bash $M/02-users-and-access/verify.sh"
v "03 processes and systemd"   srv1 "sudo bash $M/03-processes-and-systemd/verify.sh"
v "04 storage and LVM"         srv1 "sudo bash $M/04-storage-and-lvm/verify.sh"
v "05 networking (server)"     srv1 "sudo bash $M/05-networking/verify.sh"
v "05 networking (client)"     cl1  "sudo bash $M/05-networking/verify-client.sh"
v "06 hardening"               srv1 "sudo bash $M/06-hardening/verify.sh"
v "07 services (server)"       srv1 "sudo bash $M/07-services/verify.sh"
v "07 services (client)"       cl1  "sudo bash $M/07-services/verify-remote.sh"
v "07 services (log server)"   log1 "sudo bash $M/07-services/verify-log1.sh"
v "08 break-and-fix baseline"  srv1 "sudo bash $M/08-break-and-fix/verify.sh"
v "09 scripts"                 srv1 "sudo bash $M/09-automation/verify.sh"
v "09 ansible"                 cl1  "bash $M/09-automation/verify-ansible.sh"
echo; [ "$total_fail" -eq 0 ] && echo "ALL MODULES PASS" || echo "$total_fail module check(s) failed"
exit "$total_fail"
