#!/usr/bin/env bash
# Run on srv1. Gives the orders service its own IP and a name, served by our own DNS (dnsmasq).
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get install -y -qq dnsmasq dnsutils tcpdump >/dev/null
# 1. A second "service" IP on eth1, persistent through netplan
cat > /etc/netplan/60-service-ip.yaml <<'YAML'
network:
  version: 2
  ethernets:
    eth1:
      addresses:
        - 192.168.56.111/24
YAML
chmod 600 /etc/netplan/60-service-ip.yaml
netplan apply
# 2. Company DNS: answer lab.internal names, forward everything else upstream
cat > /etc/dnsmasq.d/lab.conf <<'CONF'
listen-address=192.168.56.11
bind-interfaces
no-resolv
server=75.75.75.75
address=/orders.lab.internal/192.168.56.111
address=/srv1.lab.internal/192.168.56.11
address=/cl1.lab.internal/192.168.56.12
CONF
systemctl restart dnsmasq
systemctl enable dnsmasq >/dev/null 2>&1
sleep 2
