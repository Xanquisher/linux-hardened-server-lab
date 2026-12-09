#!/usr/bin/env bash
# The "Do it" steps of Module 1 as one script. Used to test the module; read README.md to learn it.
set -e
mkdir -p /srv/lab/{logs,configs,scripts}
cd /srv/lab
printf 'alpha\nbeta\nERROR disk full\ngamma\nERROR timeout\n' > logs/app.log
cp /etc/hostname configs/hostname.bak
grep -c ERROR logs/app.log > logs/error_count.txt
grep ERROR logs/app.log | awk '{print $2}' | sort > logs/error_words.txt
ln -sf /srv/lab/logs/app.log /srv/lab/latest.log
printf '#!/usr/bin/env bash\necho "hello from $(hostname)"\n' > scripts/hello.sh
chmod 750 scripts/hello.sh
chmod 640 logs/app.log
find /srv/lab -type f -name '*.log' > /srv/lab/found_logs.txt
chown -R vagrant:vagrant /srv/lab
