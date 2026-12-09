# Module 1: Files, permissions and the shell

Goal: move around a Linux filesystem confidently, read and change permissions, and chain small commands together with pipes.

## Concept

- **Everything is a file**, in one tree starting at `/`. Config lives in `/etc`, logs in `/var/log`, user data in `/home`, your own service data in `/srv`.
- **Permissions** are three triplets: owner, group, everyone else. Each is read (4), write (2), execute (1). `750` means owner 7 (rwx), group 5 (r-x), others 0 (none).
- **Pipes** (`|`) feed one command's output into the next. Small tools that each do one thing (`grep` filter, `awk` pick columns, `sort`, `wc` count) combine into powerful one-liners. This is the daily work of reading logs.
- A **symlink** is a pointer to another path. Deleting the link does not delete the target.

## Do it

On srv1 (`vagrant ssh srv1`). Every command is also in `solution.sh`, which the test suite uses.

```bash
sudo mkdir -p /srv/lab/{logs,configs,scripts}   # -p creates parents and does not fail if present; {a,b} expands to several paths
sudo chown -R vagrant:vagrant /srv/lab          # make yourself the owner so you don't need sudo inside it
cd /srv/lab && pwd && ls -la                    # -l long format (permissions, owner), -a include hidden files
printf 'alpha\nbeta\nERROR disk full\ngamma\nERROR timeout\n' > logs/app.log   # > writes (overwrites) a file
cat logs/app.log                                # print the file
cp /etc/hostname configs/hostname.bak           # copy a real system file to practise with
grep ERROR logs/app.log                         # lines matching a pattern
grep -c ERROR logs/app.log > logs/error_count.txt            # -c counts matches
grep ERROR logs/app.log | awk '{print $2}' | sort > logs/error_words.txt   # pipeline: filter, take 2nd word, sort
ln -s /srv/lab/logs/app.log /srv/lab/latest.log # symbolic link
ls -l latest.log                                # the arrow shows what it points to
printf '#!/usr/bin/env bash\necho "hello from $(hostname)"\n' > scripts/hello.sh
./scripts/hello.sh                              # fails: "Permission denied". Read why with ls -l
chmod 750 scripts/hello.sh                      # now the owner may execute it
./scripts/hello.sh                              # works
chmod 640 logs/app.log                          # owner rw, group r, others nothing
find /srv/lab -type f -name '*.log' > /srv/lab/found_logs.txt   # search the tree by name and type
```

Explore on your own: `man chmod`, `tree /srv/lab`, `stat logs/app.log` (shows permissions in octal), `echo $?` (exit code of the last command: 0 means success).

## Break it / fix it

1. `chmod 000 /srv/lab/logs/app.log` then `cat` it. Read the error. Fix it with `chmod 640`.
2. Delete the target: `rm /srv/lab/logs/app.log` then `cat /srv/lab/latest.log`. This is a dangling symlink. Recreate the log and the link works again.
3. Run `grep ERROR /srv/lab/logs/nothere.log; echo $?`. Note the exit code is 2 (error), while a file with no matches gives 1.

## Verify

```bash
sudo bash /vagrant/modules/01-files-and-shell/verify.sh
```

## Check yourself

1. What does `chmod 640` mean, in words, for owner, group and others?
2. What does `|` do, and why is `grep ERROR app.log | sort | uniq -c` different from running the three commands separately?
3. What is the difference between `>` and `>>`?
4. If you delete the target of a symlink, what happens to the link?
5. Why does a script need the execute bit, but `bash script.sh` works without it?

## Your turn

1. Without looking at the solution, write a pipeline that prints the three most common words in `/etc/services` (hint: `tr`, `sort`, `uniq -c`, `sort -rn`, `head`). Put it in `docs/learning-log.md`.
2. In `/srv/lab`, create `private.txt` that only you can read and write, and prove with `stat` that it is mode 600.
