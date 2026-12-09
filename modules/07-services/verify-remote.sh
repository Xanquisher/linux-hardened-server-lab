#!/usr/bin/env bash
# Run on cl1 (client side) -- or on log1 (see the log check at the bottom of the README).
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "cl1 trusts the lab CA (no -k needed)"    bash -c "curl -sf --max-time 8 https://orders.lab.internal/health | grep -q ok"
check "cl1 time is synced from srv1"            bash -c "chronyc sources | grep -q 192.168.56.11"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
