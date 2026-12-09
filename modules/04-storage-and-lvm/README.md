# Module 4: Storage and LVM (the "disk is full" incident)

## Scenario
It is 3 a.m. Monitoring says `/srv/app` is 95% full and the application will start failing writes. In a company you cannot reboot or unmount a production volume. Using LVM (Logical Volume Manager) you add a new disk and grow the volume while the application keeps running. This is one of the most common real sysadmin tasks.

## Concept
- A **block device** is a raw disk (`/dev/sdb`). A **filesystem** (ext4, xfs) is the structure on it that holds files. You must create a filesystem and **mount** it to use it.
- **LVM** adds a flexible layer between disks and filesystems:
  - **PV** (physical volume): a disk or partition given to LVM.
  - **VG** (volume group): a pool made of one or more PVs.
  - **LV** (logical volume): a slice of the pool that you format and mount. LVs can grow and shrink; the pool can gain disks.
- **/etc/fstab** lists what to mount at boot. Use the filesystem **UUID**, not `/dev/sdb`, because device names can change between boots. `nofail` stops a missing disk from blocking boot.
- Always check space with `df -h` (filesystems) and inodes with `df -i`; check devices with `lsblk`.

## Do it
srv1 has two blank 2 GB disks (`/dev/sdb`, `/dev/sdc`) added by the Vagrantfile. Everything below is in `solution.sh`.

```bash
lsblk                                          # sda = OS disk; sdb and sdc are empty
sudo apt-get install -y lvm2
sudo pvcreate /dev/sdb                         # 1. give the disk to LVM
sudo vgcreate vg_data /dev/sdb                 # 2. create a pool
sudo lvcreate -L 1.5G -n lv_app vg_data        # 3. carve out a 1.5 GB volume
sudo mkfs.ext4 /dev/vg_data/lv_app             # 4. create a filesystem on it
sudo mkdir -p /srv/app
sudo blkid /dev/vg_data/lv_app                 # note the UUID
echo "UUID=<paste-uuid> /srv/app ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
sudo mount -a                                  # mounts everything in fstab; errors here would also break boot
df -h /srv/app
sudo fallocate -l 1300M /srv/app/bigdata.bin   # simulate the incident
df -h /srv/app                                 # ~95% full
# --- the fix, with no downtime ---
sudo pvcreate /dev/sdc                         # new disk into LVM
sudo vgextend vg_data /dev/sdc                 # add it to the pool
sudo lvextend -r -L +1.5G /dev/vg_data/lv_app  # -r resizes the filesystem too, online
df -h /srv/app                                 # ~46%, data untouched
sudo pvs; sudo vgs; sudo lvs                   # inspect each LVM layer
```

## Break it / fix it
1. **Bad fstab:** append a line with a wrong UUID *without* `nofail`, then run `sudo findmnt --verify` and `sudo mount -a`. Read the error. On a real server a bad fstab line can drop the machine into emergency mode at boot, so always test with `mount -a` before rebooting. Remove the line.
2. **Inodes:** `df -i /srv/app`. Create many tiny files (`for i in $(seq 1 20000); do touch /srv/app/f$i; done`). A disk can run out of inodes while showing free space; check `df -i`. Clean up with `rm /srv/app/f*`.
3. **Reboot test:** `sudo reboot`, log in again, and confirm `/srv/app` is mounted and the data is still there.

## Verify
```bash
sudo bash /vagrant/modules/04-storage-and-lvm/verify.sh
```

## Check yourself
1. Name the three LVM layers in order from disk to mounted filesystem.
2. Why does fstab use a UUID rather than `/dev/sdb`?
3. What does `lvextend -r` do beyond extending the volume?
4. How can a disk be "full" while `df -h` shows free space?
5. Why test with `mount -a` before rebooting?

## Your turn
1. Create a second volume `lv_logs` (500 MB, xfs: `mkfs.xfs`) mounted on `/var/log/app`, with a correct fstab line, and prove it survives a reboot.
2. Look up why ext4 can shrink but XFS cannot. Write two sentences in `docs/learning-log.md`.
