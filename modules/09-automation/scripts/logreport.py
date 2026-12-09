#!/usr/bin/env python3
"""logreport.py: summarise nginx access log and SSH failures as JSON. Standard library only.
Usage: sudo python3 logreport.py [--access /var/log/nginx/access.log]
"""
import argparse, collections, json, re, subprocess, sys

# nginx "combined" format: IP - - [time] "METHOD /path HTTP/x" STATUS BYTES ...
LINE = re.compile(r'^(?P<ip>\S+) \S+ \S+ \[[^\]]+\] "(?P<method>\S+) (?P<path>\S+)[^"]*" (?P<status>\d{3}) ')

def parse_access(path):
    ips, statuses, paths, bad = collections.Counter(), collections.Counter(), collections.Counter(), 0
    try:
        with open(path) as f:
            for line in f:
                m = LINE.match(line)
                if not m:
                    bad += 1
                    continue
                ips[m["ip"]] += 1
                statuses[m["status"][0] + "xx"] += 1
                paths[m["path"]] += 1
    except FileNotFoundError:
        return {"error": f"{path} not found"}
    return {
        "requests": sum(ips.values()),
        "unparsed_lines": bad,
        "status_classes": dict(statuses),
        "top_clients": ips.most_common(5),
        "top_paths": paths.most_common(5),
    }

def ssh_failures():
    out = subprocess.run(["journalctl", "-u", "ssh", "--since", "today", "--no-pager", "-o", "cat"],
                         capture_output=True, text=True).stdout
    bad_users = collections.Counter(re.findall(r"(?:Invalid user|authenticating user) (\S+)", out))
    return {"failed_attempts": len(re.findall(r"Connection closed by authenticating user|Failed password|Invalid user", out)),
            "targeted_users": bad_users.most_common(5)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--access", default="/var/log/nginx/access.log")
    a = ap.parse_args()
    json.dump({"nginx": parse_access(a.access), "ssh": ssh_failures()}, sys.stdout, indent=2)
    print()
