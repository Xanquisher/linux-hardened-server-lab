# Module 7: Core services (HTTPS, time, central logging, shared backup storage)

## Scenario
Your orders service now has to look like a real internal application: reachable over **HTTPS** with a certificate staff machines trust, with **accurate clocks** everywhere (logs from different servers must line up), **logs shipped off the server** (an attacker who owns srv1 can erase local logs), and **backups stored on another machine**. You will build these four services across three machines:

| Machine | Role in this module |
|---|---|
| srv1 | nginx reverse proxy with TLS, chrony time server, forwards logs, mounts backup share |
| cl1 | client: trusts the lab CA, syncs time from srv1 |
| log1 | central syslog receiver, NFS backup server, syncs time from srv1 |

## Concept
- **Reverse proxy:** nginx faces the network, handles TLS, and forwards to the app on localhost:8080. The app never needs to know about certificates.
- **TLS and a private CA:** a certificate proves a server's identity. Public sites use public CAs; internal sites use a **company CA**. You create the CA (`ca.crt`, `ca.key`), sign a server certificate with a **SAN** (Subject Alternative Name, the hostname browsers actually check), and install `ca.crt` on every client so they trust it. The CA **private key never leaves the CA machine** (it is mode 600 here and not in this repo).
- **chrony** keeps time via NTP. Kerberos, TLS and log correlation all break if clocks drift. Companies run an internal time source and point everything at it.
- **Central logging with rsyslog:** clients forward every message over TCP 514 to a log server, which writes one file per host. Local logs can be deleted by an intruder; the copy on log1 survives.
- **NFS** exports a directory over the network. Here log1 exports `/exports/backups` to the lab network and srv1 mounts it persistently via `/etc/fstab` (`_netdev` waits for the network, `nofail` stops a missing server blocking boot).

## Do it
Order matters: log1 first (it receives), then srv1, then cl1. Every step is scripted in `solution-log1.sh`, `solution.sh` (srv1) and `solution-client.sh` (cl1). Read the scripts as you go; they are commented.

```bash
vagrant up log1                                       # the third VM (about 2 minutes)
vagrant ssh log1                                      # then run, section by section, what solution-log1.sh does:
#   install rsyslog + nfs-kernel-server + chrony
#   rsyslog: load imtcp on 514, write /var/log/remote/<host>/syslog.log (own the directory as user syslog)
#   NFS: /etc/exports -> "/exports/backups 192.168.56.0/24(rw,sync,no_subtree_check)" ; exportfs -ra
#   chrony: "server 192.168.56.11 iburst"

vagrant ssh srv1                                      # then what solution.sh does:
sudo openssl genrsa -out ca.key 4096                  # CA key
sudo openssl req -x509 -new -key ca.key -days 825 -subj "/O=Lab/CN=Lab Internal CA" -out ca.crt
#   server key + CSR + sign with a SAN of orders.lab.internal  (see the script)
sudo nginx -t && sudo systemctl reload nginx          # ALWAYS test config before reload
openssl x509 -in /etc/ssl/lab/orders.crt -noout -text | grep -A1 'Subject Alternative'
curl -v --cacert /etc/ssl/lab/ca.crt https://orders.lab.internal/health   # read the TLS handshake lines
chronyc tracking; chronyc clients                     # time status; who syncs from us
logger -t test "hello from srv1"                      # write a log line; it should appear on log1
findmnt /mnt/backups                                  # the NFS mount

vagrant ssh cl1                                       # what solution-client.sh does:
sudo cp /vagrant/.shared/lab-ca.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates
curl https://orders.lab.internal/health               # works with NO -k flag: cl1 now trusts the CA
```

## Break it / fix it
1. **Untrusted certificate:** on cl1 remove the CA (`sudo rm /usr/local/share/ca-certificates/lab-ca.crt && sudo update-ca-certificates --fresh`) and `curl https://orders.lab.internal`. Read "unable to get local issuer certificate". This is the exact error users report when a company CA is missing. Restore the CA.
2. **Missing SAN:** reissue the server cert without the `subjectAltName` line and see modern clients reject it even though the CN matches. Learn why the SAN is mandatory.
3. **Clock skew:** on cl1 `sudo timedatectl set-ntp false; sudo date -s '+2 hours'`, run `chronyc tracking`, then `sudo timedatectl set-ntp true; sudo systemctl restart chrony; sudo chronyc makestep`. Notice what a skewed clock does to log timestamps.
4. **Log server down:** `sudo systemctl stop rsyslog` on log1, log messages on srv1, start it again, and check the messages arrive (the forwarding action queues and retries).
5. **NFS gone:** `sudo systemctl stop nfs-kernel-server` on log1, then `ls /mnt/backups` on srv1 hangs. This is the classic NFS "hung mount" problem. Restore the service.

## Verify
```bash
# on srv1:  sudo bash /vagrant/modules/07-services/verify.sh
# on cl1:   sudo bash /vagrant/modules/07-services/verify-remote.sh
# on log1:  sudo bash /vagrant/modules/07-services/verify-log1.sh
```

## Check yourself
1. Why must the CA's private key stay off client machines and out of the repository?
2. What is a SAN and why do modern browsers ignore the CN?
3. Why forward logs to another server instead of keeping them only on the host?
4. What do `_netdev` and `nofail` do in an NFS fstab line?
5. Why is accurate time a security requirement, not just a convenience?

## Your turn
1. Make nginx also protect `/admin` with HTTP basic auth (`htpasswd`) and prove an unauthenticated request gets 401.
2. Find your `sudo` activity from the last hour in log1's copy of srv1's logs, without logging into srv1.
