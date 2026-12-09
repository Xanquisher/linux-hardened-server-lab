#!/usr/bin/env bash
# Run on cl1. Point the client at the lab DNS for lab.internal only.
set -e
mkdir -p /etc/systemd/resolved.conf.d
cat > /etc/systemd/resolved.conf.d/lab.conf <<'CONF'
[Resolve]
DNS=192.168.56.11
Domains=~lab.internal
CONF
systemctl restart systemd-resolved
sleep 1
