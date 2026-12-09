# Module 10: Capstone and the Red Hat family (Rocky Linux)

Two parts. Part A proves you can reproduce and defend the whole environment. Part B shows the same job on Rocky Linux, because many companies run Red Hat family systems (RHEL, Rocky, Alma, CentOS Stream, Amazon Linux) and interviewers ask about the differences.

---

## Part A: Capstone

### A1. Rebuild everything from nothing
```bash
bash scripts/rebuild.sh      # destroys and recreates srv1, cl1, log1, applies every module, then verifies
bash scripts/verify-all.sh   # the summary table on its own, any time
```
It takes about 30 minutes. A passing run prints `ALL MODULES PASS` (103 checks). If it fails, the failing check names the module to revisit. Read `scripts/rebuild.sh`: it is the **order of operations** for the whole estate, and the order is part of the lesson (log1 before srv1 because it receives; orders-api before networking because DNS points at it; the Ansible key before the playbook).

### A2. Explain it (the interview part)
Without notes, in front of a friend or a camera, answer:
1. A new server must be production-ready. Walk through the order you would build and harden it, and why that order.
2. Users say the orders site is down. Walk through your first 10 minutes. (Use the layered method from Module 5 and the challenges from Module 8.)
3. How would a disk-full alarm at 3 a.m. be handled without downtime? (Module 4.)
4. Show how you prove a server still has its hardening after a reboot, and after an Ansible run. (Modules 6, 8, 9.)
5. What would you monitor and alert on that this lab does not yet cover? (See "Not covered" in the main README.)

### A3. Production readiness review
Write a one-page checklist in `docs/learning-log.md` that you would hand to a teammate for any new Linux server: accounts and sudo, SSH, firewall, patching, time, logging, backups, monitoring, documentation. For each item name the module here where you practised it.

---

## Part B: Rocky Linux 9 comparison

A separate, optional VM (`rocky1`, 192.168.56.14, 1 GB RAM) so it only uses memory when you want it. Same goal as Modules 3, 6 and 7: run the orders service behind nginx. Different tools.

```bash
cd modules/10-capstone/rocky
vagrant up                       # the first time downloads the Rocky box
vagrant ssh
sudo bash /vagrant/modules/10-capstone/rocky/solution-rocky.sh   # read it first; it explains each step
sudo bash /vagrant/modules/10-capstone/rocky/verify.sh
vagrant halt                     # when done
```

### The key differences

| Task | Ubuntu (what you built) | Rocky / RHEL family |
|---|---|---|
| Install software | `apt install nginx` | `dnf install nginx` |
| Package files | `.deb`, `dpkg -l` | `.rpm`, `rpm -qa` |
| SSH service name | `ssh` | `sshd` |
| Network config | netplan (YAML) | NetworkManager: `nmcli`, `nmtui` |
| Firewall front end | nftables directly (or `ufw`) | `firewalld`: `firewall-cmd` |
| Mandatory access control | AppArmor (profiles per program) | **SELinux** (labels on everything), enforcing by default |
| nginx config location | `sites-available` + `sites-enabled` | `/etc/nginx/conf.d/*.conf` |
| Default user | `ubuntu`/`vagrant` | `rocky`/`vagrant`; wheel group (not sudo) |
| Release cycle | LTS every 2 years | 10-year support per major release |

### The classic SELinux lesson
The solution script sets up nginx as a reverse proxy to the app on port 5000. **It fails with HTTP 502** even though the app, nginx and the firewall are all fine. In the original run:
```
boolean OFF: 502
boolean ON: 200
```
SELinux is blocking nginx (`httpd_t`) from connecting out to port 5000. This is the single most common "it works everywhere except RHEL" problem. How to find and fix it, step by step:
```bash
getenforce                                              # Enforcing
sudo setsebool -P httpd_can_network_connect 0           # (re)create the broken state
curl -i http://localhost/health                         # 502 Bad Gateway
sudo journalctl -t setroubleshoot -n 5 --no-pager       # SELinux explains the denial and suggests the fix
sudo ausearch -m avc -ts today | tail                   # the raw audit denial (AVC)
sudo getsebool -a | grep httpd_can_network              # find the boolean
sudo setsebool -P httpd_can_network_connect 1           # -P = persistent across reboots
curl -i http://localhost/health                         # 200
```
**Never "fix" this by disabling SELinux.** Turning it off (`setenforce 0`, `SELINUX=disabled`) is a security finding in any audit. Find the right boolean, port label (`semanage port`) or file label (`restorecon`) instead.

Other commands to try: `ls -Z /opt/orders` (see the labels), `ps -eZ | grep nginx` (see the process context), `sudo semanage port -l | grep http_port_t`, `sudo firewall-cmd --list-all`, `sudo firewall-cmd --permanent --add-port=8443/tcp && sudo firewall-cmd --reload`.

Two more real gotchas this VM surfaced while building it:
- **IPv6 `localhost`:** `curl localhost` tries `::1` first. nginx's stock server listens on IPv6 but a vhost with only `listen 80;` does not, so `localhost` hit the wrong server (404) while `127.0.0.1` worked. The fix is `listen [::]:80;` in the vhost.
- **Stock default server:** Rocky's `nginx.conf` already defines a `server_name _` on port 80. Your own `server` block must match by name, or you silently get the default page.

### Check yourself
1. What does `setsebool -P` do and what does `-P` mean?
2. Where do you look first when a service works locally but a proxy to it returns 502 on RHEL?
3. Why is `setenforce 0` not an acceptable fix?
4. Which command replaces `ufw`/raw nftables on Rocky, and what does `--permanent` do?
5. Name three differences between Ubuntu and Rocky that would trip up a new admin.

### Your turn
1. On rocky1, change the app to port 5001, update nginx, and fix the 502 using a **port label** instead of the boolean (`semanage port -a -t http_port_t -p tcp 5001`). Explain the difference between the two fixes.
2. Add `ssh` hardening to rocky1 using the drop-in from Module 6, and note what is different (service name, config directory defaults).
3. Write 5 lines in `docs/learning-log.md` on when you would choose Ubuntu and when Rocky.
