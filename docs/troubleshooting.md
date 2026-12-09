# Troubleshooting log

| Symptom | Cause | Fix |
|---|---|---|

## Module 0: `vagrant up` times out waiting for the VM to boot
**Symptom:** "Timed out while waiting for the machine to boot", even after raising `boot_timeout` to 600 seconds.
**Diagnosis:** `VBoxManage controlvm lab-srv1 screenshotpng out.png` showed the console frozen at "Begin: Loading essential drivers". The VirtualBox log (`VBox.log`) said "VT-x is not available" and "Attempting fall back to NEM": with WSL2 installed, Windows owns the hardware virtualization and VirtualBox runs on top of it.
**Cause:** On that backend, the Ubuntu 24.04 guest hung at boot with 2 vCPUs.
**Fix:** 1 vCPU per VM (set in the Vagrantfile). Boot takes about 100 seconds, which is slow but reliable.
**Also learned:** a VM started outside Vagrant (`VBoxManage startvm`) does not get the `/vagrant` shared folder. Use `vagrant halt` then `vagrant up`.

## Module 5: netplan "Permissions for ... too open" warnings
Cosmetic. They refer to files shipped by the Vagrant base box. `chmod 600` them to silence the warning.

## Module 6: fail2ban never bans anyone
With key-only SSH, bad logins are logged as preauth connection closes, which the default sshd filter ignores. Fix: `mode = aggressive` in the jail (done in `files/fail2ban-lab.conf`). Test with 8 failed password attempts from cl1, then `fail2ban-client status sshd`.

## Module 6: Lynis score
Baseline 63, after hardening 69 (Lynis from the Ubuntu repo, run with --quick). Remaining suggestions are listed in /var/log/lynis.log; the "Your turn" task works through two of them.

## Module 7: rsyslog "Permission denied" creating /var/log/remote/<host>
rsyslog drops privileges to the `syslog` user. The directory must be owned by `syslog:adm` (fixed in solution-log1.sh).

## General: Windows line endings break Linux scripts
If a file edited on Windows gets CRLF endings, `nft`, `bash` and unit files fail with confusing "unexpected junk" or `` errors. The repo forces LF via `.gitattributes`; when editing from Windows tools, convert with `sed -i "s/$//" FILE`.

## Module 9: Ansible "the role 'common' was not found"
Set `roles_path = roles` in ansible.cfg, or Ansible only looks next to the playbook.

## Module 9: verify-ansible.sh on cl1 fails before keys are shared
Order: run solution-controller.sh on cl1 FIRST (creates the key), then solution-targets.sh on srv1 and log1.
