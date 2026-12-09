#!/usr/bin/env bash
# Module 4 as a script: build an LVM volume, fill it, then grow it online by adding a second disk.
set -e
apt-get install -y -qq lvm2 >/dev/null
pvcreate -y /dev/sdb
vgcreate vg_data /dev/sdb
lvcreate -y -L 1.5G -n lv_app vg_data
mkfs.ext4 -q /dev/vg_data/lv_app
mkdir -p /srv/app
UUID=$(blkid -s UUID -o value /dev/vg_data/lv_app)
grep -q "$UUID" /etc/fstab || echo "UUID=$UUID /srv/app ext4 defaults,nofail 0 2" >> /etc/fstab
mount -a
# Simulate the incident: the volume fills up
fallocate -l 1300M /srv/app/bigdata.bin
df -h /srv/app
# The fix, online (no unmount, no downtime): add the second disk and grow volume + filesystem together
pvcreate -y /dev/sdc
vgextend vg_data /dev/sdc
lvextend -r -L +1.5G /dev/vg_data/lv_app
df -h /srv/app
