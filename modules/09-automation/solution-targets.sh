#!/usr/bin/env bash
# Run (with sudo) on srv1 and log1: let the control node's key log in as vagrant.
set -e
f=/home/vagrant/.ssh/authorized_keys
grep -qf /vagrant/.shared/cl1.pub "$f" || cat /vagrant/.shared/cl1.pub >> "$f"
