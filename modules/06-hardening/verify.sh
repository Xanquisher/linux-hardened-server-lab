#!/usr/bin/env bash
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "SSH: password login disabled"       bash -c "sshd -T | grep -qx 'passwordauthentication no'"
check "SSH: root login disabled"           bash -c "sshd -T | grep -qx 'permitrootlogin no'"
check "SSH: MaxAuthTries is 3"             bash -c "sshd -T | grep -qx 'maxauthtries 3'"
check "firewall: input policy is drop"     bash -c "nft list chain inet filter input | grep -q 'policy drop'"
check "firewall: loaded at boot"           systemctl is-enabled --quiet nftables
check "firewall: orders-api still reachable locally" bash -c "curl -sf --max-time 5 http://192.168.56.111:8080/health"
check "fail2ban: sshd jail running"        bash -c "fail2ban-client status sshd | grep -q 'Currently failed'"
check "auditd: identity rule loaded"       bash -c "auditctl -l | grep -q -- '-k identity'"
check "auditd: sudoers rule loaded"        bash -c "auditctl -l | grep -q -- '-k sudoers'"
check "sysctl: syn cookies on"             bash -c "test \$(sysctl -n net.ipv4.tcp_syncookies) = 1"
check "sysctl: redirects refused"          bash -c "test \$(sysctl -n net.ipv4.conf.all.accept_redirects) = 0"
check "unattended-upgrades enabled"        bash -c "grep -q '\"1\"' /etc/apt/apt.conf.d/20auto-upgrades"
check "Lynis score improved"               bash -c "test \$(cat /var/lib/lab/lynis_after.txt) -gt \$(cat /var/lib/lab/lynis_before.txt)"
echo; echo "Lynis hardening index: before=$(cat /var/lib/lab/lynis_before.txt 2>/dev/null) after=$(cat /var/lib/lab/lynis_after.txt 2>/dev/null)"
echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
