#!/usr/bin/env bash
# Deploys the orders-api service exactly as README.md walks through.
set -e
M=/vagrant/modules/03-processes-and-systemd/files
id svc-orders >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin svc-orders
install -d -o root -g svc-orders -m 750 /opt/orders
install -o root -g svc-orders -m 750 $M/orders_api.py /opt/orders/orders_api.py
install -m 644 $M/orders-api.service /etc/systemd/system/orders-api.service
install -m 644 $M/orders-backup.service /etc/systemd/system/orders-backup.service
install -m 644 $M/orders-backup.timer /etc/systemd/system/orders-backup.timer
systemctl daemon-reload
systemctl enable --now orders-api.service
systemctl enable --now orders-backup.timer
sleep 2
