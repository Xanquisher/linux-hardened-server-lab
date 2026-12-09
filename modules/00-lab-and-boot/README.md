# Module 0: The lab and how Linux boots

Goal: build two Ubuntu 24.04 servers you can destroy and rebuild in minutes, and understand what happens between "power on" and a login prompt.

## Concept

**Why VMs and not WSL2?** WSL2 shares the Windows kernel and has no real boot process, disks or firewall of its own. Later modules partition disks, change the bootloader-adjacent settings, run a firewall and break networking on purpose. Those need a real machine, and a VM is a real machine for that purpose.

**Why Vagrant?** A `Vagrantfile` describes the VMs as text. `vagrant up` builds them, `vagrant destroy` deletes them. When you wreck a server in Module 8, you rebuild it instead of reinstalling.

**The boot chain** (each step hands off to the next):
1. Firmware (BIOS/UEFI) finds a disk and loads the bootloader.
2. Bootloader (GRUB) loads the kernel and an initial RAM disk (initramfs).
3. The kernel starts, detects hardware, mounts the root filesystem.
4. The kernel starts PID 1, which on Ubuntu is **systemd**.
5. systemd starts services in dependency order until the target (like `multi-user.target`) is reached, then you get a login.

**The lab network:** srv1 = 192.168.56.11, cl1 = 192.168.56.12. A VirtualBox host-only network joins them and your PC. Each VM also has a second NAT interface for internet access.

## Do it

Prerequisites: VirtualBox and Vagrant installed, virtualization enabled in BIOS. Tested with VirtualBox 7.2 and Vagrant 2.4 on Windows 11 with WSL2 installed. Each VM has 1 vCPU (see `docs/troubleshooting.md` for why) and takes about 2 minutes to boot.

```bash
vagrant up                 # builds both VMs from the Vagrantfile; first run downloads the box (~600 MB)
vagrant status             # shows both as "running"
vagrant ssh srv1           # log in to the server
```

Now inside srv1, run each command and read the output:

```bash
cat /etc/os-release        # which distro and version this is
uname -r                   # the kernel version
ps -p 1 -o comm=           # PID 1: should print "systemd"
systemctl get-default      # the boot target (multi-user.target on a server)
systemd-analyze            # how long firmware, kernel and userspace took to boot
systemd-analyze blame | head   # the slowest services at boot
journalctl -b | head -40   # the boot log of this boot: kernel lines first, then services
ip -br addr                # network interfaces and IPs, brief format
ping -c2 192.168.56.12     # can srv1 reach cl1?
free -h; df -h /           # memory and disk, human-readable
```

Why these: `journalctl -b` and `systemd-analyze` are the first tools you reach for when a server boots slowly or fails, and `ip -br addr` is the first check for any network complaint.

## Break it / fix it

1. On srv1, keep your current session open and run `sudo systemctl stop ssh.socket ssh`. Your open session survives, but open a second terminal and run `vagrant ssh srv1`: it fails, because nothing is listening on port 22 (confirm with `ss -tlnp | grep :22`). Fix it from the first session with `sudo systemctl start ssh`. Lesson: an existing SSH session outlives the service, so never close your only session before testing a change.
2. Run `sudo ip link set eth1 down`. Ping cl1 from srv1. It fails. Run `sudo ip link set eth1 up` and ping again. Interface names can differ; confirm with `ip -br addr`.

## Verify

```bash
vagrant ssh srv1 -c "sudo bash /vagrant/modules/00-lab-and-boot/verify.sh"
```

Every line should say PASS. Anything FAIL: see `docs/troubleshooting.md`.

## Check yourself

1. Name the five stages from power-on to login prompt.
2. What is PID 1 and why does it matter?
3. What command shows the log of the current boot only?
4. Why does the lab use a host-only network in addition to NAT?
5. What does `vagrant destroy` do, and why is that useful here?

## Your turn

1. Find the three slowest services at boot with `systemd-analyze blame` and look up what one of them does (`systemctl status <name>`). Write one sentence in `docs/learning-log.md`.
2. Run `vagrant halt` then `vagrant up` and compare `systemd-analyze` before and after. Note the difference.

## When done

Run `vagrant halt` so the VMs stop using RAM. `vagrant up` brings them back in under a minute.
