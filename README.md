# Linux Hardened Server Lab

Build three Linux servers on your own computer, set up a small company application on them, lock them down, break them on purpose, and fix them again. Every step has an automatic check that tells you PASS or FAIL.

## Table of contents

1. [Overview](#1-overview)
2. [What you will learn](#2-what-you-will-learn)
3. [What you will build](#3-what-you-will-build)
4. [Prerequisites](#4-prerequisites)
5. [Quick start](#5-quick-start)
6. [The lessons (modules)](#6-the-lessons-modules)
7. [How to know it works](#7-how-to-know-it-works)
8. [Project layout](#8-project-layout)
9. [Key terms in plain words](#9-key-terms-in-plain-words)
10. [Problems found while testing](#10-problems-found-while-testing)
11. [Limits of this project](#11-limits-of-this-project)
12. [Cleaning up](#12-cleaning-up)
13. [License](#13-license)

## 1. Overview

### The story
Imagine you have just joined a company as a system administrator. The company has built a small internal application for handling orders, and it is your job to put it on a server so people can use it. A good administrator does not just copy the program over and walk away. They make sure that:

- the application starts by itself and restarts if it crashes,
- people reach it by a name (like `orders.lab.internal`) over a secure connection (HTTPS),
- the server's clock is correct,
- the server's logs are copied to another machine, so they survive if the server is attacked or breaks,
- the server is backed up,
- only the right people can log in, and attackers are kept out,
- the whole thing can be rebuilt quickly if something goes wrong at 3 a.m.

This project walks you through all of that, one small lesson at a time.

### What makes it different from just reading about Linux
You do not only read. For each lesson you type the commands, see what happens, then deliberately break something and repair it. At the end of every lesson a script checks your work and prints PASS or FAIL, so you always know whether you got it right.

### Everything runs on your own computer
You do not need a cloud account or any money. The lab uses **virtual machines**: pretend computers that run inside a window on your real computer. They are created and destroyed with one command.

## 2. What you will learn

By the end you will have practised:

- Starting, stopping and monitoring programs as proper services (`systemd`)
- Creating users and groups, and giving people only the access they need (`sudo`)
- Adding disk space to a running server without turning it off (LVM)
- Giving a server a fixed address and a friendly name, and tracing network problems layer by layer
- Locking a server down: key-only SSH logins, a firewall that blocks everything by default, automatic banning of attackers, and an audit log of who did what
- Setting up a secure website with your own certificate authority
- Sending all server logs to one central place
- Sharing a backup folder between machines (NFS)
- Writing small Bash and Python tools to check a server's health
- Using Ansible to make many servers match one description, and to repair them when they drift
- Finding and fixing seven faults that were planted on purpose
- Comparing Ubuntu with Rocky Linux (the Red Hat family), including SELinux

## 3. What you will build

Three virtual servers, joined by a private network that exists only on your computer:

```mermaid
flowchart LR
    subgraph Host["Your PC (VirtualBox + Vagrant)"]
      subgraph Net["Private lab network 192.168.56.0/24"]
        CL1["cl1 (.12)<br/>the client and Ansible control machine"]
        SRV1["srv1 (.11, service address .111)<br/>the application server:<br/>web server with HTTPS, the orders app,<br/>DNS, time, extra disks, firewall,<br/>attacker blocking, audit log"]
        LOG1["log1 (.13)<br/>the log and backup server:<br/>collects logs, shares backup folder"]
      end
    end
    CL1 -- "HTTPS to orders.lab.internal" --> SRV1
    CL1 -- "Ansible over SSH (key only)" --> SRV1
    CL1 -- "Ansible over SSH" --> LOG1
    SRV1 -- "sends all logs" --> LOG1
    SRV1 -- "saves backups to" --> LOG1
    CL1 -. "asks srv1 for names and time" .-> SRV1
    LOG1 -. "asks srv1 for time" .-> SRV1
```

In plain words:

| Server | Its job |
|---|---|
| **srv1** | Runs the orders application and everything around it. This is the server you spend most time on. |
| **cl1** | Acts like a staff member's computer. You use it to visit the application and to run Ansible against the other servers. |
| **log1** | Receives logs from srv1 and stores backups, like a company's central log and backup server. |

An optional fourth machine, **rocky1** (Rocky Linux 9), is used in the last lesson to compare Ubuntu with the other big Linux family.

## 4. Prerequisites

### Your computer
- Windows, macOS or Linux with about **16 GB of memory**. The lab uses about 4 GB while running.
- About **20 GB of free disk space**.
- Virtualization switched on in the BIOS or UEFI (most computers have this on already).

### Software to install first
| Software | Why you need it | Where to get it |
|---|---|---|
| VirtualBox 7.x | Runs the pretend computers | [virtualbox.org](https://www.virtualbox.org/) |
| Vagrant 2.4 or newer | Creates and deletes the pretend computers from a text file | [developer.hashicorp.com/vagrant](https://developer.hashicorp.com/vagrant) |
| Git | Downloads this project | [git-scm.com](https://git-scm.com/) |

On Windows, use **Git Bash** (installed with Git) to type the commands in this README.

### What you should already know
Nothing special. If you can open a terminal and type a command, you can start. The lessons explain each idea before they use it.

### Tested on
Windows 11 with VirtualBox 7.2.14 and Vagrant 2.4.9. If WSL2 is installed on Windows, each virtual machine gets 1 processor. See [Problems found while testing](#10-problems-found-while-testing).

## 5. Quick start

**Step 1. Download the project.**
```bash
git clone https://github.com/Xanquisher/linux-hardened-server-lab.git
cd linux-hardened-server-lab
```

**Step 2. Create the three servers.** The first time, Vagrant downloads a base image of about 600 MB, so this takes a while.
```bash
vagrant up
```

**Step 3. Log in to the first server.**
```bash
vagrant ssh srv1
```

**Step 4. Start the first lesson.** Open `modules/00-lab-and-boot/README.md` and follow it.

### Two ways to use this project

| If you want to... | Do this |
|---|---|
| **Learn** | Work through the modules in order. Do **not** run `solution.sh` first. It exists to prove the module works and to check your work afterwards. |
| **See the finished result quickly** | Run `bash scripts/rebuild.sh`. It destroys and rebuilds everything, applies every module and checks them. It takes about 30 minutes. |

> **No `make` on your computer?** Every shortcut in the `Makefile` is just one short command. Open the file, copy the line under the shortcut you want and run it. Or install `make` (`sudo apt install make` on Ubuntu).

## 6. The lessons (modules)

Each module has a README (the idea, the commands, a break-and-fix exercise, review questions and a "Your turn" task), a `solution.sh` script and a `verify.sh` checker.

| # | Lesson | The real-world task | What you practise |
|---|---|---|---|
| 0 | Lab and boot | Build a server estate you can rebuild | Vagrant, VirtualBox, how Linux starts up |
| 1 | Files and shell | Day-one administrator work | Files, permissions, pipes, searching text |
| 2 | Users and access | Welcome two new teams | Users, groups, safe use of `sudo`, shared folders |
| 3 | Processes and services | Run the app the way a company does | `systemd` services, restart rules, sandboxing, timers, logs |
| 4 | Storage | A "disk is 95% full" emergency | LVM, growing a disk while it runs, mounting by ID |
| 5 | Networking | Give a service an address and a name | IP addresses, DNS, packet capture, step-by-step troubleshooting |
| 6 | Hardening | Pass the security baseline | Key-only SSH, firewall, attacker banning, audit log, Lynis score |
| 7 | Services | Make it look like production | HTTPS with a private CA, time sync, central logging, NFS backups |
| 8 | Break and fix | Be the person on call | Seven planted faults, plus a test that everything survives a reboot |
| 9 | Automation | Make many servers match one description | Bash and Python tools, Ansible, drift correction |
| 10 | Capstone | Prove it and compare it | One-command rebuild, Rocky Linux, SELinux, firewalld |

## 7. How to know it works

Running `scripts/verify-all.sh` after a full rebuild gave this result:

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
```

That is **103 checks**. The run came after `bash scripts/rebuild.sh` destroyed all three servers and rebuilt them from scratch.

Other results:
- **Security score.** The Lynis tool grades how hardened a server is. The score went from **63 before hardening to 69 after** (Lesson 6). It is a progress marker, not a certificate.
- **Survives a reboot.** After restarting srv1, all checks in Lessons 3 to 8 still passed. This shows the settings are saved permanently and are not just temporary.

## 8. Project layout

```
Vagrantfile                 describes the three servers
Makefile                    shortcuts: up, halt, destroy, rebuild, verify-all
modules/NN-name/            one folder per lesson: README.md, solution*.sh, verify*.sh, files/
modules/10-capstone/rocky/  the optional Rocky Linux server
scripts/rebuild.sh          destroy, rebuild, apply every module, verify
scripts/verify-all.sh       run every checker and print the summary
docs/                       runbook, troubleshooting log, learning log
```

## 9. Key terms in plain words

| Term | What it means |
|---|---|
| **Virtual machine (VM)** | A pretend computer running inside a window on your real one. |
| **Vagrant** | A tool that creates VMs from a text file, so you can rebuild them in one command. |
| **VirtualBox** | The program that actually runs the VMs. |
| **systemd** | The part of Linux that starts programs, keeps them running and records their logs. |
| **LVM** | A flexible way to manage disk space, so you can add space later without stopping the server. |
| **DNS** | The system that turns a name like `orders.lab.internal` into an address. |
| **Firewall (nftables)** | A gatekeeper that decides which network traffic is allowed in. "Default deny" means everything is blocked unless you allow it. |
| **SSH** | A secure way to log in to another computer over the network. |
| **fail2ban** | A watchman that bans an address after too many failed login attempts. |
| **auditd** | A recorder that keeps an audit trail of important actions on the server. |
| **TLS / HTTPS** | The lock on a website that scrambles the traffic so others cannot read it. |
| **Certificate authority (CA)** | The organisation that vouches that a website's certificate is genuine. Here you build your own, private one. |
| **NTP / chrony** | Keeps the server's clock correct. |
| **rsyslog** | Sends log messages to a central server. |
| **NFS** | Lets one machine use a folder that lives on another. |
| **Ansible** | A tool that describes how servers should look and makes them match. |
| **Idempotent** | Safe to run again and again. If nothing needs changing, it changes nothing. |
| **SELinux** | An extra layer of security on Rocky Linux that limits what each program may touch. |
| **Lynis** | A tool that scores how well a server is hardened. |

## 10. Problems found while testing

These real problems came up while the lab was being built and tested. Each one is explained in more detail in [docs/troubleshooting.md](docs/troubleshooting.md).

- **Servers froze at startup on some Windows computers.** With WSL2 installed, VirtualBox runs on the Windows hypervisor and servers with two or more processors hang when they start. The fix is one processor per server.
- **fail2ban banned nobody.** With password login turned off, failed logins do not look like the usual attacks. The fix was setting `mode = aggressive`. The lesson is to test that a security tool actually fires, not only that it is installed.
- **A security check was wrong, not the server.** The test looked for the wrong text in the audit tool's output.
- **Log folders could not be created.** The logging program runs as a limited user, so it needed permission on the folder.
- **Windows line endings broke a Linux file.** Windows adds an invisible extra character at the end of each line, and the firewall rejected the file. The project now forces Linux line endings.
- **On Rocky Linux, the web server returned an error until a SELinux setting was changed.** Also, `localhost` pointed to the IPv6 address first, which reached the wrong website.

## 11. Limits of this project

- It is a **lab on virtual machines**, not a real company system. It uses one network, a private certificate authority, no real DNS provider and no cloud.
- There is **no monitoring dashboard** and **no company-wide login system**. Monitoring is covered in the Docker and Kubernetes project.
- The hardening is a **sensible baseline**, not a compliance certificate.
- The servers are **slow to start** (about 100 seconds each) because of the one-processor limit on Windows with WSL2.
- Passwords and keys here are **lab-only**. Never use them anywhere real.

## 12. Cleaning up

| Goal | Command |
|---|---|
| Pause the servers and free your computer's memory | `vagrant halt` |
| Delete the servers completely (you can rebuild them later) | `vagrant destroy -f` |

## 13. License

MIT. See [LICENSE](LICENSE).
