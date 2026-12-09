#!/usr/bin/env bash
# Run on srv1 AFTER solution-log1.sh. TLS reverse proxy, time server, log forwarding, NFS backup mount.
set -e
export DEBIAN_FRONTEND=noninteractive
F=/vagrant/modules/07-services/files
apt-get install -y -qq nginx chrony nfs-common >/dev/null
# --- DNS record for log1
grep -q log1.lab.internal /etc/dnsmasq.d/lab.conf || echo 'address=/log1.lab.internal/192.168.56.13' >> /etc/dnsmasq.d/lab.conf
systemctl restart dnsmasq
# --- private CA + server certificate with a SAN (browsers require the SAN)
mkdir -p /etc/ssl/lab /vagrant/.shared; cd /etc/ssl/lab
if [ ! -f ca.key ]; then
  openssl genrsa -out ca.key 4096 2>/dev/null
  openssl req -x509 -new -key ca.key -sha256 -days 825 -subj "/O=Lab/CN=Lab Internal CA" -out ca.crt
  openssl genrsa -out orders.key 2048 2>/dev/null
  openssl req -new -key orders.key -subj "/O=Lab/CN=orders.lab.internal" -out orders.csr
  printf 'subjectAltName=DNS:orders.lab.internal\nbasicConstraints=CA:FALSE\n' > san.ext
  openssl x509 -req -in orders.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 365 -sha256 -extfile san.ext -out orders.crt 2>/dev/null
  chmod 600 ca.key orders.key
fi
cp ca.crt /vagrant/.shared/lab-ca.crt          # public cert only; clients install it to trust our CA
# --- nginx
install -m 644 $F/orders-nginx.conf /etc/nginx/sites-available/orders
ln -sf /etc/nginx/sites-available/orders /etc/nginx/sites-enabled/orders
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable --now nginx >/dev/null 2>&1; systemctl reload nginx
# --- firewall (adds 80/443/123 from the lab network)
install -m 755 /vagrant/modules/06-hardening/files/nftables.conf /etc/nftables.conf
nft -f /etc/nftables.conf
# --- time server: serve the lab network
grep -q '^allow 192.168.56.0/24' /etc/chrony/chrony.conf || printf 'allow 192.168.56.0/24\nlocal stratum 10\n' >> /etc/chrony/chrony.conf
systemctl restart chrony
# --- forward ALL logs to log1
echo '*.* action(type="omfwd" target="192.168.56.13" port="514" protocol="tcp" action.resumeRetryCount="-1" queue.type="linkedList" queue.size="10000")' > /etc/rsyslog.d/90-forward.conf
systemctl restart rsyslog
# --- NFS backup mount, persistent
mkdir -p /mnt/backups
grep -q '/exports/backups' /etc/fstab || echo '192.168.56.13:/exports/backups /mnt/backups nfs defaults,_netdev,nofail 0 0' >> /etc/fstab
systemctl daemon-reload; mount -a
logger -t lab-test "module 7 log forwarding test from $(hostname)"
cp /var/backups/orders/*.tgz /mnt/backups/ 2>/dev/null || tar czf /mnt/backups/orders-manual.tgz -C /opt orders
sleep 2
