# Module 3: Processes and systemd (deploy a service the way a company does)

## Scenario
A developer hands you a small internal web service, `orders-api`, and says "run it on srv1". A hobbyist would start it in a terminal. In a company it must: run as its own low-privilege account, start at boot, restart itself after a crash, log somewhere searchable, be sandboxed, and have a scheduled backup. systemd does all of this. This is the core sysadmin job.

## Concept
- A **process** is a running program with a PID, an owner, and a parent. `ps`, `top` and `kill` inspect and control them. Signals: `SIGTERM` (15) asks nicely, `SIGKILL` (9) cannot be caught.
- **systemd** is PID 1. It manages **units**: `.service` (a daemon), `.timer` (a schedule, like cron but integrated), `.target` (a group, like "multi-user").
- **Unit files** go in `/etc/systemd/system/`. After editing, run `systemctl daemon-reload`.
- **Service accounts**: a daemon should run as its own system user with no login shell, so a compromise does not give root.
- **journald** collects stdout/stderr of every service. You query it with `journalctl`, no log files to hunt for.

## Files in this module
- `files/orders_api.py`: the "application" (a small Python web server, port 8080).
- `files/orders-api.service`: the unit file. Read it line by line; each directive is commented or explained below.
- `files/orders-backup.service` and `.timer`: a one-shot backup job and its 02:00 schedule.

Key unit-file lines: `User=svc-orders` (not root), `Restart=on-failure` + `RestartSec=2` (self-heal), `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome`, `PrivateTmp` (sandboxing: the service sees a read-only OS and a private /tmp), `WantedBy=multi-user.target` (start at boot).

## Do it
On srv1 (`vagrant ssh srv1`). The whole sequence is in `solution.sh`.

```bash
sudo useradd --system --no-create-home --shell /usr/sbin/nologin svc-orders   # service account: no home, no login
sudo install -d -o root -g svc-orders -m 750 /opt/orders                      # app directory, readable by the service only
sudo install -o root -g svc-orders -m 750 /vagrant/modules/03-processes-and-systemd/files/orders_api.py /opt/orders/
sudo cp /vagrant/modules/03-processes-and-systemd/files/orders-*.{service,timer} /etc/systemd/system/
sudo systemctl daemon-reload                       # make systemd re-read unit files
sudo systemctl enable --now orders-api.service     # enable = start at boot; --now = start immediately
systemctl status orders-api                        # state, PID, last log lines
curl -s localhost:8080/health | jq                 # test the service
curl -s localhost:8080/ | jq
ps -o pid,user,cmd -C python3                      # confirm it runs as svc-orders
journalctl -u orders-api -n 10 --no-pager          # its logs; add -f to follow live
sudo systemctl enable --now orders-backup.timer
systemctl list-timers --all | grep orders          # when it will next fire
sudo systemctl start orders-backup.service         # run the backup now instead of waiting for 02:00
ls -l /var/backups/orders/
```

Process tools to try: `top` (q to quit), `ps aux --sort=-%mem | head`, `pstree -p | head`.

## Break it / fix it (this is what on-call looks like)
1. **Crash recovery:** `sudo kill -9 $(systemctl show -p MainPID --value orders-api)`, then `systemctl status orders-api` within 2 seconds, and again after 3. It restarts itself. Check `journalctl -u orders-api` to see the crash recorded.
2. **Typo in the unit file:** change `ExecStart=` to a wrong path, `daemon-reload`, `restart`. Read `systemctl status` and `journalctl -xeu orders-api` to find the error ("No such file or directory"). Fix and restart.
3. **Crash loop:** make the app exit immediately (e.g. `ExecStart=/bin/false`). Watch `Restart=on-failure` retry, then systemd give up ("start-limit-hit"). Fix, then `sudo systemctl reset-failed orders-api` before restarting. This error confuses beginners; now you have seen it.

## Verify
```bash
sudo bash /vagrant/modules/03-processes-and-systemd/verify.sh
```

## Check yourself
1. What is the difference between `systemctl enable` and `systemctl start`?
2. Why run the service as `svc-orders` instead of root?
3. What does `Restart=on-failure` do, and when would it NOT restart the service?
4. Where do you look first when a service will not start?
5. Why use a systemd timer rather than cron here? (Name two benefits.)

## Your turn
1. Add `MemoryMax=100M` to the unit file and check it took effect with `systemctl show orders-api -p MemoryMax`. Explain in `docs/learning-log.md` what happens to a service that exceeds it.
2. Write a second timer that runs a command every 5 minutes (`OnUnitActiveSec=5min`) and confirm it with `systemctl list-timers`.
