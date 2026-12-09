#!/usr/bin/env bash
# Run as root on rocky1. Same orders service + nginx proxy as the Ubuntu lab, the Red Hat way.
set -e
D=/vagrant/modules/10-capstone/rocky
M=/vagrant/modules/03-processes-and-systemd/files
dnf -y -q install nginx python3 policycoreutils-python-utils setroubleshoot-server >/dev/null
# --- service account + app (app moved to port 5000 to demonstrate an SELinux port rule)
id svc-orders >/dev/null 2>&1 || useradd --system --no-create-home --shell /sbin/nologin svc-orders
install -d -o root -g svc-orders -m 750 /opt/orders
sed 's/8080/5000/' $M/orders_api.py > /opt/orders/orders_api.py
chown root:svc-orders /opt/orders/orders_api.py; chmod 750 /opt/orders/orders_api.py
sed 's#/usr/bin/python3#/usr/bin/python3#' $M/orders-api.service > /etc/systemd/system/orders-api.service
systemctl daemon-reload; systemctl enable --now orders-api
# --- nginx (note: Rocky has no sites-available; config goes in /etc/nginx/conf.d)
cp $D/rocky-nginx.conf /etc/nginx/conf.d/orders.conf
nginx -t
setsebool -P httpd_can_network_connect 0   # start from the default (blocked) state so you can see the failure
systemctl enable --now nginx; systemctl restart nginx
sleep 2
echo "BEFORE the SELinux fix, HTTP status through nginx: $(curl -s -o /dev/null -w '%{http_code}' http://localhost/health)  (502 = SELinux blocked nginx)"
echo "--- what SELinux says:"; ausearch -m avc -ts today 2>/dev/null | grep -m1 -o "denied .*" | cut -c1-150 || true
# --- the fix: allow the web server to make outbound connections to the app (a SELinux boolean)
setsebool -P httpd_can_network_connect 1
# --- firewalld: open HTTP permanently
systemctl enable --now firewalld
firewall-cmd --permanent --add-service=http >/dev/null
firewall-cmd --reload >/dev/null
sleep 1
echo "AFTER the fix: $(curl -s -o /dev/null -w '%{http_code}' http://localhost/health)"
