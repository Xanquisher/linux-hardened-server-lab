#!/usr/bin/env bash
# Run on srv1 (needs Module 3 done: orders-api on port 8080).
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "service IP 192.168.56.111 is on eth1"  bash -c "ip -4 addr show eth1 | grep -q 192.168.56.111"
check "service IP is persistent (netplan file)" test -f /etc/netplan/60-service-ip.yaml
check "dnsmasq is active"                     systemctl is-active --quiet dnsmasq
check "DNS port 53 is listening"              bash -c "ss -lun | grep -q '192.168.56.11:53'"
check "orders-api listens on 8080"            bash -c "ss -ltn | grep -q ':8080'"
check "DNS: orders.lab.internal -> .111"      bash -c "dig +short @192.168.56.11 orders.lab.internal | grep -qx 192.168.56.111"
check "DNS: other names are forwarded"        bash -c "dig +short +time=3 @192.168.56.11 archive.ubuntu.com | grep -q ."
check "service answers on the service IP"     bash -c "curl -sf --max-time 5 http://192.168.56.111:8080/health"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
