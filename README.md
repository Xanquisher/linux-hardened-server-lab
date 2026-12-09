# Linux Hardened Server Lab

A small company server estate built on virtual machines: an application server, a client, and a log/backup server. You deploy a service, harden the server to a security baseline, break it on purpose, fix it, and rebuild everything with automation. Each module teaches the concept, shows the commands with reasons, and ends with an automated PASS/FAIL check.

```mermaid
flowchart LR
    subgraph Host["Your PC (VirtualBox + Vagrant)"]
      subgraph Net["Host-only network 192.168.56.0/24"]
        CL1["cl1 (.12)<br/>client + Ansible control node"]
        SRV1["srv1 (.11, service IP .111)<br/>nginx TLS -> orders-api :8080<br/>DNS, time server, LVM disks<br/>nftables, fail2ban, auditd"]
        LOG1["log1 (.13)<br/>central syslog :514<br/>NFS backups"]
      end
    end
    CL1 -- "HTTPS orders.lab.internal" --> SRV1
    CL1 -- "Ansible over SSH (key only)" --> SRV1
    CL1 -- "Ansible over SSH" --> LOG1
    SRV1 -- "all logs (TCP 514)" --> LOG1
    SRV1 -- "NFS: /mnt/backups" --> LOG1
    CL1 -. "DNS + NTP" .-> SRV1
    LOG1 -. "NTP" .-> SRV1
```

An optional fourth VM, `rocky1` (Rocky Linux 9), is used in Module 10 to compare Ubuntu with the Red Hat family, including SELinux and firewalld.

## Problem / scenario
A new internal application must go into production. A real team needs it to run as a managed service, resolve by name over HTTPS, keep accurate time, ship logs off the host, back up to another machine, pass a security baseline, survive reboots, and be rebuildable from code when something goes wrong at 3 a.m. This lab builds exactly that, step by step.

## What this lab contains

| Module | Real-world task | Skills practised |
|---|---|---|
| 0 Lab and boot | Build a rebuildable server estate | Vagrant, VirtualBox, boot chain, systemd basics |
| 1 Files and shell | Day-one admin work | Filesystem, permissions, pipes, grep/awk, symlinks |
| 2 Users and access | Onboard two teams | Users, groups, sudo least privilege, setgid shared directories |
| 3 Processes and systemd | Deploy an internal web service the company way | systemd units, service accounts, restart policy, sandboxing, timers, journald |
| 4 Storage and LVM | "Disk is 95% full" incident | PV/VG/LV, online resize, fstab by UUID, inodes |
| 5 Networking | Give a service an IP and a DNS name | iproute2, netplan, dnsmasq, split DNS, tcpdump, layered troubleshooting |
| 6 Hardening | Meet the security baseline | Key-only SSH, nftables default-deny, fail2ban, auditd, sysctl, Lynis before/after score |
| 7 Services | Make it look like production | nginx TLS with a private CA, chrony, central rsyslog, NFS backups |
| 8 Break and fix | Be on call | 7 fault-finding challenges with a self-test, reboot-survival test |
| 9 Automation | Make many servers match one baseline | Bash and Python tooling, Ansible roles, idempotency, drift correction |
| 10 Capstone | Prove and compare | One-command rebuild, readiness review, Rocky Linux, SELinux, firewalld |

Every module has `README.md` (concept, commands, break/fix, questions, "Your turn" tasks), a `solution.sh` that performs the same steps (used to test the module), and a `verify.sh` that prints PASS/FAIL.

## Repository layout
```
Vagrantfile                 the three VMs (srv1, cl1, log1)
Makefile                    make up | halt | destroy | rebuild | verify-all
modules/NN-name/            README.md, solution*.sh, verify*.sh, files/
modules/10-capstone/rocky/  optional Rocky Linux VM
scripts/rebuild.sh          destroy + rebuild + apply every module + verify
scripts/verify-all.sh       run every verify script, print a summary table
docs/                       runbook, troubleshooting log, learning log
```

## How to reproduce
Prerequisites:
- A PC or Mac with 16 GB RAM (the lab uses about 4 GB while running) and about 20 GB free disk.
- Hardware virtualization enabled in BIOS/UEFI.
- [VirtualBox](https://www.virtualbox.org/) 7.x and [Vagrant](https://developer.hashicorp.com/vagrant) 2.4+.
- Git. On Windows, use Git Bash for the `bash scripts/...` commands.

Tested on: Windows 11 with VirtualBox 7.2.14 and Vagrant 2.4.9 (WSL2 installed, so VirtualBox runs on the Windows hypervisor; see the 1 vCPU note below).

```bash
git clone https://github.com/Xanquisher/linux-hardened-server-lab.git
cd linux-hardened-server-lab
vagrant up                      # creates srv1, cl1, log1 (first run downloads the base box, about 600 MB)
vagrant ssh srv1                # start Module 0: modules/00-lab-and-boot/README.md
```

To learn: work through the modules in order. Do not run `solution.sh` first; it is there to prove the module works and to check your work. When you finish, or if you get stuck, compare with it.

To build everything automatically and verify it (about 30 minutes; this destroys and recreates the VMs):
```bash
bash scripts/rebuild.sh
```

> **No `make` installed?** Each `make` target is one short command. Open the `Makefile`, copy the line under the target you want, and run it. Install `make` with `sudo apt install make` (Ubuntu) if you prefer.

Stop the VMs when you are not using them so they release RAM: `vagrant halt`.

## Results / verification
`scripts/verify-all.sh` output from a full rebuild:

```
00 lab and boot                    srv1  Result: 7 passed, 0 failed
01 files and shell                 srv1  Result: 8 passed, 0 failed
02 users and access                srv1  Result: 11 passed, 0 failed
03 processes and systemd           srv1  Result: 10 passed, 0 failed
04 storage and LVM                 srv1  Result: 8 passed, 0 failed
05 networking (server)             srv1  Result: 8 passed, 0 failed
05 networking (client)             cl1   Result: 4 passed, 0 failed
06 hardening                       srv1  Result: 13 passed, 0 failed
07 services (server)               srv1  Result: 12 passed, 0 failed
07 services (client)               cl1   Result: 2 passed, 0 failed
07 services (log server)           log1  Result: 4 passed, 0 failed
08 break-and-fix baseline          srv1  Result: 7 passed, 0 failed
09 scripts                         srv1  Result: 4 passed, 0 failed
09 ansible                         cl1   Result: 5 passed, 0 failed

ALL MODULES PASS

(103 checks. This ran after `bash scripts/rebuild.sh` destroyed all three VMs and rebuilt them from the Vagrantfile and the module solution scripts.)
```

Lynis hardening index (Ubuntu 24.04, `lynis audit system --quick`): **63 before hardening, 69 after** (Module 6). The score is a progress marker; remaining suggestions are listed in the Lynis report.

All checks in Modules 3 to 8 were re-run after rebooting srv1 and still passed, which shows the configuration is persistent and not just live state.

## What I learned
Real problems found while building and testing, each documented in [docs/troubleshooting.md](docs/troubleshooting.md):
- With WSL2 installed, VirtualBox runs on the Windows hypervisor and Ubuntu guests with 2 or more vCPUs hang at boot. Fix: 1 vCPU per VM.
- fail2ban banned nobody until `mode = aggressive` was set, because with password login disabled the failures do not match the default sshd filter. Lesson: test that a security tool fires, not only that it is installed.
- A security check I wrote looked for the wrong text in `auditctl` output; the server was right and the test was wrong.
- rsyslog could not create per-host log directories because it runs as the `syslog` user.
- Windows line endings (CRLF) silently break Linux config files (`nft` reported "unexpected junk"). The repo forces LF with `.gitattributes`.
- On Rocky Linux, an nginx proxy returns 502 until the SELinux boolean `httpd_can_network_connect` is enabled, and `localhost` resolves to IPv6 first, which hit the wrong nginx server.

## Not covered / honest limits
- This is a lab on VMs, not a production environment: one network segment, a private CA, no real DNS provider, no cloud.
- No monitoring or alerting stack (Prometheus, Grafana) and no central authentication (LDAP, SSO). Monitoring appears in the Docker and Kubernetes project.
- Hardening is a sensible baseline, not a compliance certification (no CIS benchmark audit, no SELinux or AppArmor profile authoring).
- The 1 vCPU limit makes the VMs slow to boot (about 100 seconds). That is a limitation of VirtualBox on a Windows host with WSL2, not of the lab design.
- Passwords and keys in this repo are lab-only defaults. Never reuse them anywhere real.

## License
MIT. See [LICENSE](LICENSE).
