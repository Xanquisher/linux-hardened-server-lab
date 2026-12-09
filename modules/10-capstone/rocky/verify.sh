#!/usr/bin/env bash
# Run as root on rocky1.
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "this is Rocky Linux 9"                 grep -q 'Rocky Linux' /etc/os-release
check "SELinux is Enforcing"                  bash -c "test \$(getenforce) = Enforcing"
check "orders-api is active"                  systemctl is-active --quiet orders-api
check "orders-api runs as svc-orders"         bash -c "ps -o user= -p \$(systemctl show -p MainPID --value orders-api) | grep -qx svc-orders"
check "nginx proxies to the app (HTTP 200)"   bash -c "test \$(curl -s -o /dev/null -w '%{http_code}' http://localhost/health) = 200"
check "SELinux boolean httpd_can_network_connect is on" bash -c "getsebool httpd_can_network_connect | grep -q on"
check "firewalld is running with http allowed" bash -c "firewall-cmd --list-services | grep -qw http"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
