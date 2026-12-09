#!/usr/bin/env bash
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "alice exists, in developers"      bash -c "id -nG alice | grep -qw developers"
check "bob exists, in ops"               bash -c "id -nG bob | grep -qw ops"
check "/srv/shared/dev is root:developers" bash -c "test \"\$(stat -c %U:%G /srv/shared/dev)\" = root:developers"
check "/srv/shared/dev has setgid + 2770" bash -c "test \$(stat -c %a /srv/shared/dev) = 2770"
check "alice can write in shared dir"    sudo -u alice touch /srv/shared/dev/alice.txt
check "files inherit group developers"   bash -c "test \"\$(stat -c %G /srv/shared/dev/alice.txt)\" = developers"
check "bob can NOT write in shared dir"  bash -c "! sudo -u bob touch /srv/shared/dev/bob.txt"
check "bob sudoers file is valid"        visudo -cf /etc/sudoers.d/bob-readonly
check "bob can run journalctl via sudo"  bash -c "sudo -u bob sudo -n journalctl -n1"
check "bob can NOT run apt via sudo"     bash -c "! sudo -u bob sudo -n apt update"
check "alice password is locked"         bash -c "passwd -S alice | awk '{print \$2}' | grep -q L"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
