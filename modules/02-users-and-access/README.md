# Module 2: Users, groups and sudo

Goal: control who can do what. Create users and groups, share a directory safely, and give one user narrow admin rights instead of full root.

## Concept

- Every file and process belongs to a **user** and a **group**. `id alice` shows identity; accounts are listed in `/etc/passwd`, hashed passwords in `/etc/shadow` (root-only).
- **Least privilege**: give people only what the job needs. Logging in as root, or `sudo` for everything, is the opposite of that.
- **sudo** runs one command as root. Rules live in `/etc/sudoers` and `/etc/sudoers.d/`. Always edit with `visudo` (or check with `visudo -cf FILE`): a syntax error in sudoers can lock you out of admin access.
- **setgid on a directory** (the leading `2` in `2770`) makes new files inherit the directory's group, so a team can share files without fixing permissions each time.

## Do it

On srv1 (`vagrant ssh srv1`). Everything is also in `solution.sh`.

```bash
sudo groupadd developers; sudo groupadd ops                  # two teams
sudo useradd -m -s /bin/bash -G developers alice             # -m home dir, -s login shell, -G extra groups
sudo useradd -m -s /bin/bash -G ops bob
id alice; id bob                                             # confirm group membership
sudo mkdir -p /srv/shared/dev
sudo chown root:developers /srv/shared/dev                   # group developers owns it
sudo chmod 2770 /srv/shared/dev                              # rwx owner+group, nothing for others, plus setgid
sudo -u alice touch /srv/shared/dev/alice.txt                # run a command as alice
ls -l /srv/shared/dev                                        # file group is "developers" thanks to setgid
sudo -u bob touch /srv/shared/dev/bob.txt                    # fails: bob is not in developers
echo 'bob ALL=(ALL) NOPASSWD: /usr/bin/systemctl status *, /usr/bin/journalctl' | sudo tee /etc/sudoers.d/bob-readonly
sudo chmod 440 /etc/sudoers.d/bob-readonly                   # sudoers files must not be writable
sudo visudo -cf /etc/sudoers.d/bob-readonly                  # syntax check: "parsed OK"
sudo -u bob sudo -n journalctl -n 3                          # allowed
sudo -u bob sudo -n apt update                               # refused: not on the list
sudo passwd -l alice                                         # lock her password (SSH keys can still work, see Module 6)
sudo passwd -S alice                                         # status "L" means locked
```

## Break it / fix it

1. Write a bad rule: `echo 'bob ALL=(ALL) NOPASSWD ALL' | sudo tee /etc/sudoers.d/broken` (missing colon). Run `sudo visudo -cf /etc/sudoers.d/broken` and read the error. Remove the file. Lesson: check before you rely on it, because a broken sudoers file can disable sudo for everyone.
2. Remove the setgid bit with `sudo chmod 770 /srv/shared/dev`, create a new file as alice, and look at its group. Restore with `2770`.

## Verify

```bash
sudo bash /vagrant/modules/02-users-and-access/verify.sh
```

## Check yourself

1. What is the difference between a user's primary group and supplementary groups?
2. Why is `visudo` used instead of editing the sudoers file directly?
3. What does the `2` in `2770` do?
4. Why is a limited sudoers rule better than adding bob to the `sudo` group?
5. What does locking a password (`passwd -l`) not prevent?

## Your turn

1. Create a user `carol` in `developers` and confirm she can read alice's file but a user outside the group cannot.
2. Write a sudoers rule that lets `bob` restart only the `ssh` service, and prove he cannot restart `cron`.
