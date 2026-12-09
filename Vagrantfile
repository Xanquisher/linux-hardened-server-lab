# Two Ubuntu 24.04 VMs: srv1 (the server we build and harden) and cl1 (a client for testing).
# Host-only network 192.168.56.0/24 lets the VMs and your PC talk, but nothing outside.

BOX = "bento/ubuntu-24.04"

Vagrant.configure("2") do |config|
  config.vm.box = BOX
  config.vm.box_check_update = false
  # VirtualBox on Windows with WSL2/Hyper-V active boots slowly; allow 10 minutes.
  config.vm.boot_timeout = 600

  # The repo is shared into every VM at /vagrant, so verify scripts are available inside.
  config.vm.synced_folder ".", "/vagrant"

  {
    # 1 vCPU each: with 2+ vCPUs the guest hangs at boot when VirtualBox runs on the
    # Windows hypervisor (WSL2 installed). See docs/troubleshooting.md.
    "srv1" => { ip: "192.168.56.11", mem: 2048, cpus: 1 },
    "cl1"  => { ip: "192.168.56.12", mem: 1024, cpus: 1 },
    "log1" => { ip: "192.168.56.13", mem: 768,  cpus: 1 },   # central log + backup server (Module 7)
  }.each do |name, spec|
    config.vm.define name do |node|
      node.vm.hostname = name
      node.vm.network "private_network", ip: spec[:ip]
      # srv1 gets two extra 2 GB disks (/dev/sdb, /dev/sdc) for the storage module (LVM).
      if name == "srv1"
        node.vm.disk :disk, size: "2GB", name: "data1"
        node.vm.disk :disk, size: "2GB", name: "data2"
      end
      node.vm.provider "virtualbox" do |vb|
        vb.name   = "lab-#{name}"
        vb.memory = spec[:mem]
        vb.cpus   = spec[:cpus]
        vb.gui    = false
      end
      # Same baseline on both machines, nothing fancy: refresh package lists and add a few tools.
      node.vm.provision "shell", inline: <<-SHELL
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -qq
        apt-get install -y -qq tree jq curl net-tools > /dev/null
      SHELL
    end
  end
end
