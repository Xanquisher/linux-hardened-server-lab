#!/usr/bin/env bash
# Run on cl1: trust the lab CA, sync time from srv1.
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get install -y -qq chrony ca-certificates >/dev/null
cp /vagrant/.shared/lab-ca.crt /usr/local/share/ca-certificates/lab-ca.crt
update-ca-certificates >/dev/null
sed -i 's/^pool .*/server 192.168.56.11 iburst/' /etc/chrony/chrony.conf
systemctl restart chrony
sleep 3
