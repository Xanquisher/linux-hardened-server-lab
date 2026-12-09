# Module 6: Hardening (the security baseline before production)

## Scenario
Security has a ticket: "srv1 may not go into production until it meets the baseline." You will measure the server with an auditing tool (Lynis), apply the controls auditors ask for in nearly every company, and measure again. The before and after score is your evidence, the same way a real hardening report works.

## Concept
- **Hardening** = reduce the attack surface and add detection. No single control is enough (defense in depth).
- **Key-only SSH:** passwords can be guessed by bots, keys cannot realistically be. Disable password login and root login.
- **Host firewall (nftables):** default **deny** inbound, then allow only what the server needs. nftables is the modern replacement for iptables.
- **fail2ban:** watches logs for repeated failures (for example failed SSH logins) and temporarily bans the source IP via the firewall.
- **auditd:** the kernel audit system records who changed sensitive files (`/etc/passwd`, sudoers, SSH config). It is what an investigation uses after an incident.
- **sysctl hardening:** kernel network settings (SYN cookies, no ICMP redirects, reverse-path filtering).
- **Automatic security updates** close known vulnerabilities without waiting for a person.
- **Lynis** audits a system and gives a "hardening index" (0-100) plus a list of suggestions. Treat the score as a progress marker, not a goal in itself.

> **Lock-out safety rule.** Every change here can lock you out of the server. Always keep one working SSH session open, validate before you apply (`sshd -t`, `nft -c -f`), and only then reload. The solution script does this.

## Files in this module
`files/10-hardening.conf` (sshd), `files/nftables.conf` (firewall), `files/fail2ban-lab.conf`, `files/lab.rules` (auditd), `files/99-lab-hardening.conf` (sysctl). Read each one; the comments explain the reasons.

## Do it
All steps are scripted in `solution.sh`; run them one at a time to learn. On srv1:

```bash
sudo apt-get install -y lynis nftables fail2ban auditd unattended-upgrades
sudo lynis audit system --quick           # BASELINE: note the "Hardening index" at the end
sudo grep -m1 hardening_index /var/log/lynis-report.dat

# 1. SSH
sudo cp /vagrant/modules/06-hardening/files/10-hardening.conf /etc/ssh/sshd_config.d/
sudo sshd -t && sudo systemctl reload ssh     # syntax check first, then reload
sudo sshd -T | grep -E 'passwordauth|permitroot|maxauth'   # the settings sshd is really using

# 2. Firewall
sudo nft -c -f /vagrant/modules/06-hardening/files/nftables.conf   # -c = check only, change nothing
sudo cp /vagrant/modules/06-hardening/files/nftables.conf /etc/nftables.conf
sudo nft -f /etc/nftables.conf && sudo systemctl enable nftables
sudo nft list ruleset                          # read what is now enforced

# 3. fail2ban
sudo cp /vagrant/modules/06-hardening/files/fail2ban-lab.conf /etc/fail2ban/jail.d/lab.conf
sudo systemctl restart fail2ban && sudo fail2ban-client status sshd

# 4. auditd
sudo cp /vagrant/modules/06-hardening/files/lab.rules /etc/audit/rules.d/ && sudo augenrules --load
sudo auditctl -l

# 5. kernel settings, 6. automatic updates
sudo cp /vagrant/modules/06-hardening/files/99-lab-hardening.conf /etc/sysctl.d/ && sudo sysctl --system
sudo dpkg-reconfigure -plow unattended-upgrades

sudo lynis audit system --quick               # AFTER: compare the hardening index
sudo lynis show details TEST-ID               # explains any warning/suggestion in the report
```

## Break it / fix it (attack and detect)
1. **Brute force:** from cl1 run `for i in $(seq 1 8); do ssh -l bob -o PreferredAuthentications=password -o PubkeyAuthentication=no 192.168.56.11 true; done`. Password login is refused immediately (key-only). Then on srv1 look at `sudo journalctl -u ssh -n 20`.
2. **Ban:** fail2ban counts failures per source. Run the loop from step 1 again (more than 5 failures within 10 minutes) and cl1 gets banned: the 8th attempt shows `Connection closed`. Then `sudo fail2ban-client status sshd` shows the banned IP and `sudo nft list ruleset | grep -i f2b` shows the rule it added. Unban with `sudo fail2ban-client set sshd unbanip <ip>`.
3. **Audit trail:** run `sudo touch /etc/sudoers.d/test-change`, then `sudo ausearch -k sudoers -i | tail`. You see who changed what and when. Remove the file.
4. **Firewall surprise:** `sudo nft delete rule`-style mistakes are easy to make. Practise recovery: `sudo nft flush ruleset` opens everything; `sudo nft -f /etc/nftables.conf` restores the policy. Notice how a firewall that is not enabled at boot (`systemctl is-enabled nftables`) silently disappears after a reboot.

> **What I learned while testing this:** with password login disabled, failed attempts are logged as "Connection closed by authenticating user ... [preauth]", which fail2ban's default sshd filter does not count. Nothing was banned after 8 attempts until I set `mode = aggressive` in `files/fail2ban-lab.conf`. Always test that a security tool actually fires, not only that it is installed.

## Verify
```bash
sudo bash /vagrant/modules/06-hardening/verify.sh
```

## Check yourself
1. Why validate with `sshd -t` and `nft -c` before applying?
2. Why use a default-deny firewall instead of listing what to block?
3. Why does the SSH drop-in file start with `10-`?
4. What does fail2ban add that a firewall alone does not?
5. A Lynis score of 80 does not mean the server is secure. Why not?

## Your turn
1. Pick two Lynis suggestions from `/var/log/lynis.log` (look for lines starting `Suggestion`), implement them, rerun Lynis, and record the score change in `docs/learning-log.md`.
2. Add an auditd rule that watches `/var/log/auth.log` for reads, trigger it, and find the event with `ausearch`.
