#!/usr/bin/env bash
set -e
getent group developers >/dev/null || groupadd developers
getent group ops >/dev/null || groupadd ops
id alice >/dev/null 2>&1 || useradd -m -s /bin/bash -G developers alice
id bob   >/dev/null 2>&1 || useradd -m -s /bin/bash -G ops bob
mkdir -p /srv/shared/dev
chown root:developers /srv/shared/dev
chmod 2770 /srv/shared/dev
echo 'bob ALL=(ALL) NOPASSWD: /usr/bin/systemctl status *, /usr/bin/journalctl' > /etc/sudoers.d/bob-readonly
chmod 440 /etc/sudoers.d/bob-readonly
visudo -cf /etc/sudoers.d/bob-readonly
passwd -l alice >/dev/null
