#!/usr/bin/env bash
# Hardens srv1 and records a Lynis score before and after. Run as root on srv1.
set -e
export DEBIAN_FRONTEND=noninteractive
F=/vagrant/modules/06-hardening/files
mkdir -p /var/lib/lab
apt-get install -y -qq lynis nftables fail2ban auditd unattended-upgrades >/dev/null

score() { lynis audit system --quick --no-colors >/dev/null 2>&1 || true; grep -m1 '^hardening_index=' /var/log/lynis-report.dat | cut -d= -f2; }

# ---- 0. baseline score (only the first time)
[ -f /var/lib/lab/lynis_before.txt ] || score > /var/lib/lab/lynis_before.txt

# ---- 1. SSH: key-only, no root, limited retries
install -m 644 $F/10-hardening.conf /etc/ssh/sshd_config.d/10-hardening.conf
sshd -t                                  # syntax check BEFORE reloading: a broken sshd config can lock you out
systemctl reload ssh

# ---- 2. Firewall: default deny
nft -c -f $F/nftables.conf               # dry run: validate only
install -m 755 $F/nftables.conf /etc/nftables.conf
nft -f /etc/nftables.conf
systemctl enable nftables >/dev/null 2>&1

# ---- 3. fail2ban: ban repeated SSH failures
install -m 644 $F/fail2ban-lab.conf /etc/fail2ban/jail.d/lab.conf
systemctl enable fail2ban >/dev/null 2>&1
systemctl restart fail2ban

# ---- 4. auditd: audit trail for identity/sudo/SSH changes
install -m 640 $F/lab.rules /etc/audit/rules.d/lab.rules
augenrules --load >/dev/null || true
systemctl enable auditd >/dev/null 2>&1

# ---- 5. kernel network hardening
install -m 644 $F/99-lab-hardening.conf /etc/sysctl.d/99-lab-hardening.conf
sysctl --system >/dev/null

# ---- 6. automatic security updates
dpkg-reconfigure -f noninteractive unattended-upgrades >/dev/null 2>&1 || true

# ---- 7. score again
score > /var/lib/lab/lynis_after.txt
echo "Lynis hardening index: before=$(cat /var/lib/lab/lynis_before.txt) after=$(cat /var/lib/lab/lynis_after.txt)"
