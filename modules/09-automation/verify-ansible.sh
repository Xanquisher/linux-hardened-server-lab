#!/usr/bin/env bash
# Run on cl1 as vagrant (not sudo): Ansible can reach everything and the baseline is idempotent.
cd /vagrant/modules/09-automation/ansible || exit 1
export ANSIBLE_CONFIG=$PWD/ansible.cfg
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "ansible reaches srv1 and log1 (ping)"      bash -c "ansible lab -m ping | grep -c pong | grep -qx 2"
out=$(ansible-playbook playbooks/baseline.yml 2>&1)
check "baseline playbook ran without failures"    bash -c "echo '$out' | grep -E 'failed=0' | wc -l | grep -qx 2"
out2=$(ansible-playbook playbooks/baseline.yml 2>&1)
check "second run changes nothing (idempotent)"   bash -c "echo '$out2' | grep -E 'changed=0' | wc -l | grep -qx 2"
check "log1 got the SSH hardening"                bash -c "ansible log1 -m command -a 'sshd -T' | grep -qx 'passwordauthentication no'"
check "log1 syncs time from srv1"                 bash -c "ansible log1 -m command -a 'chronyc sources' | grep -q 192.168.56.11"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
