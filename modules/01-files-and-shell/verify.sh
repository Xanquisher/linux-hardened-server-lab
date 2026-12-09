#!/usr/bin/env bash
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "/srv/lab has logs, configs, scripts" bash -c "test -d /srv/lab/logs -a -d /srv/lab/configs -a -d /srv/lab/scripts"
check "app.log has 5 lines"                 bash -c "test \$(wc -l < /srv/lab/logs/app.log) -eq 5"
check "error_count.txt says 2"              bash -c "test \$(cat /srv/lab/logs/error_count.txt) -eq 2"
check "error_words.txt is sorted: disk, timeout" bash -c "test \"\$(tr '\n' ' ' < /srv/lab/logs/error_words.txt)\" = 'disk timeout '"
check "latest.log is a symlink to app.log"  bash -c "test \"\$(readlink /srv/lab/latest.log)\" = /srv/lab/logs/app.log"
check "hello.sh is mode 750"                bash -c "test \$(stat -c %a /srv/lab/scripts/hello.sh) = 750"
check "app.log is mode 640"                 bash -c "test \$(stat -c %a /srv/lab/logs/app.log) = 640"
check "found_logs.txt lists app.log"        grep -q app.log /srv/lab/found_logs.txt
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
