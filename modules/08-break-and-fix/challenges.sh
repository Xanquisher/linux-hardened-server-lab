#!/usr/bin/env bash
# Break-and-fix challenges for srv1. Run as root on srv1.
#   sudo bash challenges.sh break N     sabotage srv1 (N = 1..7)
#   sudo bash challenges.sh reset N     put it back (use "all" to reset everything)
# Do NOT read the break() functions if you want a real challenge: diagnose from symptoms only.
set -u
act=${1:-}; n=${2:-}

break_1() { sed -i 's#/opt/orders/orders_api.py#/opt/orders/orders_api.pyy#' /etc/systemd/system/orders-api.service; systemctl daemon-reload; systemctl restart orders-api 2>/dev/null || true; }
reset_1() { sed -i 's#orders_api.pyy#orders_api.py#' /etc/systemd/system/orders-api.service; systemctl daemon-reload; systemctl reset-failed orders-api 2>/dev/null; systemctl restart orders-api; }

break_2() { echo 'address=/oops' >> /etc/dnsmasq.d/lab.conf; systemctl restart dnsmasq 2>/dev/null || true; }
reset_2() { sed -i '/^address=\/oops$/d' /etc/dnsmasq.d/lab.conf; systemctl reset-failed dnsmasq 2>/dev/null; systemctl restart dnsmasq; }

break_3() { sed -i 's#/etc/ssl/lab/orders.crt#/etc/ssl/lab/order.crt#' /etc/nginx/sites-available/orders; systemctl restart nginx 2>/dev/null || true; }
reset_3() { sed -i 's#/etc/ssl/lab/order.crt#/etc/ssl/lab/orders.crt#' /etc/nginx/sites-available/orders; systemctl reset-failed nginx 2>/dev/null; systemctl restart nginx; }

break_4() { nft insert rule inet filter input tcp dport 443 drop; }
reset_4() { nft -f /etc/nftables.conf; }

break_5() {
  cat > /etc/systemd/system/report-gen.service <<'U'
[Unit]
Description=Nightly report generator
[Service]
ExecStart=/bin/sh -c 'while :; do :; done'
CPUQuota=70%
U
  systemctl daemon-reload; systemctl start report-gen
}
reset_5() { systemctl stop report-gen 2>/dev/null; rm -f /etc/systemd/system/report-gen.service; systemctl daemon-reload; }

break_6() { fallocate -l "$(df -B1 --output=avail /srv/app | tail -1 | tr -d ' ')" /srv/app/.cache_dump.tmp 2>/dev/null || true; }
reset_6() { rm -f /srv/app/.cache_dump.tmp; }

break_7() { chown root:root /opt/orders; chmod 700 /opt/orders; systemctl restart orders-api 2>/dev/null || true; }
reset_7() { chown root:svc-orders /opt/orders; chmod 750 /opt/orders; systemctl reset-failed orders-api 2>/dev/null; systemctl restart orders-api; }

case "$act" in
  break) "break_$n" ;;
  reset) if [ "$n" = all ]; then for i in 1 2 3 4 5 6 7; do "reset_$i"; done; else "reset_$n"; fi ;;
  *) sed -n '2,5p' "$0"; exit 1 ;;
esac
