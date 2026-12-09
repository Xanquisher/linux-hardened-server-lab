# Module 9: Automation (scripts and Ansible)

## Scenario
Doing the previous modules by hand once is learning. Doing them by hand on 50 servers is a mistake. This module shows the three layers of automation a Linux admin uses daily:
1. **A Bash script** for quick operational checks (`healthcheck.sh`).
2. **A Python script** for parsing and reporting (`logreport.py`).
3. **Ansible** to make many servers match a written baseline, repeatably (`ansible/`). cl1 is the "control node" that manages srv1 and log1 over SSH.

## Concept
- **A good script** has a clear purpose, takes arguments, prints readable output, and uses **exit codes** (0 = success, non-zero = problem) so other tools (cron, monitoring, CI) can act on it.
- **Python** is better than Bash once you parse structured text or need data structures. This one uses only the standard library, so it runs anywhere.
- **Ansible** is agentless: it connects over SSH and runs small "modules" that describe a **desired state** ("this file exists with this content", "this service is running"), not commands.
- **Idempotent** means running it again changes nothing if the system already matches. `changed=0` on the second run is the proof. It is why Ansible is safe to run on a schedule.
- **Handlers** run only when something changed (e.g. reload sshd only if the SSH config file changed).
- **Inventory** lists the hosts and groups; **roles** package tasks and files for reuse.

## Files in this module
```
scripts/healthcheck.sh       health report with exit codes
scripts/logreport.py         nginx + SSH summary as JSON
ansible/ansible.cfg          settings (inventory, SSH user and key, roles path)
ansible/inventory.ini        groups: web (srv1), logging (log1), lab (both)
ansible/playbooks/baseline.yml
ansible/roles/common/        tasks, handlers, files (sshd + sysctl hardening reused from Module 6)
solution-controller.sh       installs Ansible on cl1 and creates its SSH key
solution-targets.sh          authorises that key on srv1 and log1
```

## Do it
**Part 1: the scripts (on srv1)**
```bash
vagrant ssh srv1
/vagrant/modules/09-automation/scripts/healthcheck.sh ssh chrony nginx orders-api   # OK/WARN/FAIL lines, then HEALTHY
echo $?                                                  # exit code 0
/vagrant/modules/09-automation/scripts/healthcheck.sh no-such-service; echo $?      # FAIL line and exit code 1
sudo systemctl stop nginx; /vagrant/modules/09-automation/scripts/healthcheck.sh nginx; sudo systemctl start nginx
curl -sk https://localhost/health; curl -sk https://localhost/nothing   # make some web traffic first
sudo python3 /vagrant/modules/09-automation/scripts/logreport.py | jq .  # JSON summary: requests, status classes, top clients
```
Read both scripts top to bottom. Questions to ask while reading: where does each one decide pass/fail? What happens with a log line that does not match the pattern?

**Part 2: Ansible (cl1 controls srv1 and log1)**
```bash
vagrant ssh srv1 -c "sudo true"                     # (VMs must be up: vagrant up)
vagrant ssh cl1
bash /vagrant/modules/09-automation/solution-controller.sh     # install ansible-core; create key; share the public key
exit
vagrant ssh srv1 -c "sudo bash /vagrant/modules/09-automation/solution-targets.sh"   # authorise the key
vagrant ssh log1 -c "sudo bash /vagrant/modules/09-automation/solution-targets.sh"
vagrant ssh cl1
cd /vagrant/modules/09-automation/ansible
ansible lab -m ping                                  # "pong" from both = SSH and Python work
ansible-playbook playbooks/baseline.yml --check --diff    # DRY RUN: shows what WOULD change, changes nothing
ansible-playbook playbooks/baseline.yml              # apply for real; read the PLAY RECAP
ansible-playbook playbooks/baseline.yml              # again: changed=0 everywhere (idempotent)
ansible lab -m command -a "sshd -T" | grep passwordauth     # ad-hoc command on every host
```
Always run with `--check --diff` first on anything that matters.

## Break it / fix it
1. **Drift:** on log1 run `sudo rm /etc/sysctl.d/99-lab-hardening.conf` and `echo "# hand edit" | sudo tee -a /etc/motd`. From cl1 run the playbook. Ansible reports `changed=2` and restores both. This is configuration drift being corrected automatically.
2. **Bad YAML:** add a stray tab or wrong indent in `roles/common/tasks/main.yml`; run `ansible-playbook --syntax-check playbooks/baseline.yml` and read the error. Fix it.
3. **Lost key:** `ssh-keygen` a new key on cl1 without authorising it, run `ansible lab -m ping`, and read "Permission denied (publickey)". Fix by running `solution-targets.sh` again.
4. **Rebuild test (the real payoff):** `vagrant destroy -f log1 && vagrant up log1`, then authorise the key and run the baseline. A brand-new server reaches the standard configuration in one command. Compare with doing Module 6 by hand.

## Verify
```bash
# on srv1:                 sudo bash /vagrant/modules/09-automation/verify.sh
# on cl1 (no sudo!):       bash /vagrant/modules/09-automation/verify-ansible.sh
```

## Check yourself
1. What does "idempotent" mean and how do you demonstrate it?
2. What is the difference between `command: sysctl --system` and a module like `ansible.builtin.copy`?
3. Why do handlers exist instead of just running the task every time?
4. Why use `--check --diff` before a real run?
5. Why does the health check script use exit codes and not just print text?

## Your turn
1. Add a task to the `common` role that installs `fail2ban`, and prove idempotency with two runs.
2. Extend `healthcheck.sh` to check that the NFS mount `/mnt/backups` is present (only when it exists in fstab), and use it from a cron entry or systemd timer that logs the result with `logger`.
3. Add a `--json` flag to `healthcheck.sh` that prints results as JSON using `jq -n`.
