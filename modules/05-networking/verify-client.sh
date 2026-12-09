#!/usr/bin/env bash
# Run on cl1 after solution-client.sh.
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "cl1 uses lab DNS for lab.internal"     bash -c "resolvectl status | grep -q 192.168.56.11"
check "cl1 resolves orders.lab.internal"      bash -c "getent hosts orders.lab.internal | grep -q 192.168.56.111"
check "cl1 can reach the service by name"     bash -c "curl -sf --max-time 5 http://orders.lab.internal:8080/health | grep -q ok"
check "cl1 still resolves public names"       getent hosts archive.ubuntu.com
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
