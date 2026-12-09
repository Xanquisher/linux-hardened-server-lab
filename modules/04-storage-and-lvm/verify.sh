#!/usr/bin/env bash
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "volume group vg_data spans both disks" bash -c "test \$(pvs --noheadings -o vg_name | grep -c vg_data) -eq 2"
check "logical volume lv_app exists"          lvs vg_data/lv_app
check "lv_app is mounted on /srv/app"         bash -c "findmnt -n -o SOURCE /srv/app | grep -q lv_app"
check "mount is in /etc/fstab by UUID"        bash -c "grep -E '^UUID=.* /srv/app ext4' /etc/fstab"
check "fstab entries are all valid"           findmnt --verify --fstab
check "filesystem was grown past 2.5 GB"      bash -c "test \$(df -BM --output=size /srv/app | tail -1 | tr -dc 0-9) -gt 2500"
check "data survived the resize"              bash -c "test -s /srv/app/bigdata.bin"
check "volume is under 60% full again"        bash -c "test \$(df --output=pcent /srv/app | tail -1 | tr -dc 0-9) -lt 60"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
