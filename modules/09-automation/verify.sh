#!/usr/bin/env bash
# Run on srv1: the two scripts work.
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
S=/vagrant/modules/09-automation/scripts
check "healthcheck.sh reports HEALTHY on a good server"   bash -c "$S/healthcheck.sh ssh chrony nginx orders-api | grep -q HEALTHY"
check "healthcheck.sh exits non-zero for a dead service"  bash -c "! $S/healthcheck.sh no-such-service"
check "logreport.py prints valid JSON with nginx+ssh keys" bash -c "curl -sk https://localhost/health >/dev/null; python3 $S/logreport.py | jq -e '.nginx and .ssh'"
check "logreport.py counted our request"                  bash -c "python3 $S/logreport.py | jq -e '.nginx.requests >= 1'"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
