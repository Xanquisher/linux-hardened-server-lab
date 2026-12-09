# Module 8: Break and fix (the on-call challenges)

## Scenario
You are on call. Alerts fire and users complain. In each challenge a script quietly breaks something on srv1, and you must find the cause **from symptoms only**, fix it properly, and prove it with the health check. This is the most valuable module for interviews: troubleshooting is the job.

Rules:
- **Do not read the `break_N` functions in `challenges.sh`.** That is cheating yourself.
- Work like a professional: state the symptom, form a hypothesis, test it, fix, confirm, write one line in `docs/learning-log.md`.
- Use the method from Module 5: start from what users see and work layer by layer.

## How it works
```bash
vagrant ssh srv1
sudo bash /vagrant/modules/08-break-and-fix/verify.sh           # all PASS = healthy
sudo bash /vagrant/modules/08-break-and-fix/challenges.sh break 1   # sabotage (N = 1..7)
# ... investigate and fix ...
sudo bash /vagrant/modules/08-break-and-fix/verify.sh           # confirm your fix worked
sudo bash /vagrant/modules/08-break-and-fix/challenges.sh reset 1   # only if you give up: restore
```
Do the challenges in any order, one at a time. `challenges.sh reset all` restores everything.

## Challenges, symptoms, and hints
Hints are folded. Try for 10 minutes before opening one.

**1. "The orders application is down."** Symptom: `curl http://localhost:8080/health` fails; users see 502 Bad Gateway from the website.
<details><summary>Hint</summary>Is the service running? <code>systemctl status orders-api</code> and <code>journalctl -xeu orders-api</code>. Read the error literally; compare the path it tries with the files that exist.</details>

**2. "Nobody can resolve internal names."** Symptom: `dig @192.168.56.11 orders.lab.internal` times out; cl1 cannot find the site by name though the IP works.
<details><summary>Hint</summary>Is the DNS daemon running? <code>systemctl status dnsmasq</code>, then <code>dnsmasq --test</code> checks the config syntax and names the bad line.</details>

**3. "The website is gone but the app works."** Symptom: port 8080 answers, port 443 does not.
<details><summary>Hint</summary><code>systemctl status nginx</code>, then <code>nginx -t</code> to find the problem; check that the files named in the config exist (<code>ls /etc/ssl/lab</code>).</details>

**4. "HTTPS times out from other machines."** Symptom: from cl1 `curl https://orders.lab.internal` hangs, yet on srv1 nginx is running and listening on 443.
<details><summary>Hint</summary>Timeout = something silently drops packets. Look at the firewall rules in order: <code>sudo nft -a list chain inet filter input</code>. A rule above the allow rule wins. Restore the intended policy from <code>/etc/nftables.conf</code>.</details>

**5. "srv1 is very slow."** Symptom: commands lag, the monitoring graph shows CPU pinned.
<details><summary>Hint</summary><code>top</code> (or <code>systemd-cgtop</code>) shows the culprit. Which systemd unit does it belong to (<code>systemctl status PID</code>)? Stop it, and disable or remove it so it does not return. Real fix: also ask who created it.</details>

**6. "The application cannot save files."** Symptom: writes under `/srv/app` fail with "No space left on device".
<details><summary>Hint</summary><code>df -h /srv/app</code> then <code>du -ah /srv/app | sort -h | tail</code>. Hidden files start with a dot: use <code>ls -la</code>. Check Module 4 for how to add space if the data is legitimate; here, decide whether the file is.</details>

**7. "orders-api won't start after a restart."** Symptom: the service fails with "Permission denied" even though the file exists.
<details><summary>Hint</summary>The service runs as <code>svc-orders</code>. Test as that user: <code>sudo -u svc-orders cat /opt/orders/orders_api.py</code>. Then compare <code>ls -ld /opt/orders</code> with Module 3's setup.</details>

## Reboot test (do this once everything is healthy)
Real servers reboot. Prove that your work survives:
```bash
# from your PC, in the repo folder:
vagrant reload srv1
vagrant ssh srv1 -c "sudo bash /vagrant/modules/08-break-and-fix/verify.sh"
```
Then rerun the `verify.sh` of Modules 3 to 7. In the original build all 58 checks passed after a reboot. If one of yours fails, you have found a "works now, breaks at reboot" bug: usually something started with `systemctl start` but never `enable`d, or a firewall rule loaded live but not saved to `/etc/nftables.conf`.

## Check yourself
1. What is the first question to ask when a user reports "the site is down"?
2. How do you tell a refused connection from a dropped one?
3. Why test as the service's own user (`sudo -u svc-orders`) instead of root?
4. Why is "I restarted it and it works" an incomplete fix?
5. For challenge 5, why is finding the process only half the answer?

## Your turn
Design a challenge of your own (for example: a wrong line in `/etc/fstab`, an expired certificate, a full inode table). Add it as `break_8`/`reset_8` in `challenges.sh` and a check in `verify.sh`, then have someone else solve it. Writing a good failure is the best way to learn how systems fail.

## Maintainer self-test
`sudo bash selftest.sh` breaks each challenge, checks that `verify.sh` notices, resets it, and checks recovery. It passed 7/7 in the original build.
