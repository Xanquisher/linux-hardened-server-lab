#!/usr/bin/env bash
# Run on log1 FIRST: central syslog receiver + NFS backup share + time sync from srv1.
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get install -y -qq rsyslog nfs-kernel-server chrony >/dev/null
# --- central logging: accept syslog over TCP 514, one directory per sending host
cat > /etc/rsyslog.d/10-receive.conf <<'CONF'
module(load="imtcp")
input(type="imtcp" port="514")
template(name="PerHost" type="string" string="/var/log/remote/%HOSTNAME%/syslog.log")
if ($fromhost-ip startswith "192.168.56.") then { action(type="omfile" dynaFile="PerHost") stop }
CONF
mkdir -p /var/log/remote
chown syslog:adm /var/log/remote   # rsyslog runs as user syslog and must be able to create per-host directories
systemctl restart rsyslog
# --- NFS export for backups, lab network only
mkdir -p /exports/backups
chown nobody:nogroup /exports/backups; chmod 777 /exports/backups
echo '/exports/backups 192.168.56.0/24(rw,sync,no_subtree_check)' > /etc/exports
exportfs -ra
systemctl enable --now nfs-kernel-server >/dev/null 2>&1
# --- time: sync from srv1 (the lab's time server)
sed -i 's/^pool .*/server 192.168.56.11 iburst/' /etc/chrony/chrony.conf
systemctl restart chrony
