#!/usr/bin/env bash
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "svc-orders is a system account with no login shell" bash -c "getent passwd svc-orders | grep -q nologin"
check "orders-api is active"            systemctl is-active --quiet orders-api
check "orders-api starts at boot"       systemctl is-enabled --quiet orders-api
check "API answers on /health"          bash -c "curl -sf localhost:8080/health | jq -e '.status==\"ok\"'"
check "process runs as svc-orders, not root" bash -c "ps -o user= -p \$(systemctl show -p MainPID --value orders-api) | grep -qx svc-orders"
check "service is sandboxed (ProtectSystem=strict)" bash -c "systemctl show orders-api -p ProtectSystem --value | grep -qx strict"
check "service restarts after kill -9"  bash -c "kill -9 \$(systemctl show -p MainPID --value orders-api); sleep 5; systemctl is-active --quiet orders-api"
check "journal has request logs"        bash -c "curl -s localhost:8080/ >/dev/null; sleep 1; journalctl -u orders-api -n 5 --no-pager | grep -q GET"
check "backup timer is active"          systemctl is-active --quiet orders-backup.timer
check "backup job produces an archive"  bash -c "systemctl start orders-backup.service && ls /var/backups/orders/*.tgz"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
