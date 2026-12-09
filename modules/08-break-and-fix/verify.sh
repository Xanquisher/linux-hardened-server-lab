#!/usr/bin/env bash
# Health check for srv1. Run it after each challenge. Run as root on srv1.
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "1 orders-api service is running"       systemctl is-active --quiet orders-api
check "2 DNS server answers orders.lab.internal" bash -c "dig +short +time=2 +tries=1 @192.168.56.11 orders.lab.internal | grep -qx 192.168.56.111"
check "3 nginx is running"                    systemctl is-active --quiet nginx
check "4 HTTPS reachable through the firewall" bash -c "curl -sf --max-time 5 --cacert /etc/ssl/lab/ca.crt --resolve orders.lab.internal:443:192.168.56.11 https://orders.lab.internal/health"
check "5 no CPU hog (nothing over 25% CPU right now)" bash -c "test \$(top -bn2 -d1 | awk '/PID USER/{i++; next} i==2 && NF>=12 {print int(\$9); exit}') -lt 25"
check "6 /srv/app has free space (<95% used)" bash -c "test \$(df --output=pcent /srv/app | tail -1 | tr -dc 0-9) -lt 95"
check "7 orders-api can read its files (app dir ok)" bash -c "sudo -u svc-orders test -r /opt/orders/orders_api.py"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
