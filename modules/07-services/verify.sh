#!/usr/bin/env bash
# Run on srv1.
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
check "nginx config is valid"                   nginx -t
check "nginx is active and enabled"             bash -c "systemctl is-active --quiet nginx && systemctl is-enabled --quiet nginx"
check "HTTP redirects to HTTPS"                 bash -c "curl -s -o /dev/null -w '%{http_code}' http://192.168.56.111/ | grep -q 301"
check "HTTPS works and cert chain validates"    bash -c "curl -sf --cacert /etc/ssl/lab/ca.crt --resolve orders.lab.internal:443:127.0.0.1 https://orders.lab.internal/health | grep -q ok"
check "certificate has the right SAN"           bash -c "openssl x509 -in /etc/ssl/lab/orders.crt -noout -text | grep -q 'DNS:orders.lab.internal'"
check "TLS 1.0/1.1 are refused"                 bash -c "! curl -s --tlsv1.1 --tls-max 1.1 --cacert /etc/ssl/lab/ca.crt --resolve orders.lab.internal:443:127.0.0.1 https://orders.lab.internal/health"
check "private keys are mode 600"               bash -c "test \$(stat -c %a /etc/ssl/lab/orders.key) = 600 -a \$(stat -c %a /etc/ssl/lab/ca.key) = 600"
check "chrony is synchronised"                  bash -c "chronyc tracking | grep -q 'Leap status.*Normal'"
check "firewall allows 443 from lab only"       bash -c "nft list chain inet filter input | grep -q '192.168.56.0/24 tcp dport { 80, 443 }'"
check "NFS backup share is mounted"             bash -c "findmnt -n -t nfs4,nfs /mnt/backups"
check "backup archive exists on log1 via NFS"   bash -c "ls /mnt/backups/*.tgz"
check "log forwarding rule configured"          test -f /etc/rsyslog.d/90-forward.conf
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
