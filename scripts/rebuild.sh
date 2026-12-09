#!/usr/bin/env bash
# Rebuild the whole lab from nothing and apply every module's solution in the right order.
# Usage (from the repo root, with VirtualBox + Vagrant installed):   bash scripts/rebuild.sh
# It DESTROYS and recreates srv1, cl1 and log1. Takes about 25-30 minutes. Output is also written to rebuild.log.
set -u
cd "$(dirname "$0")/.."
exec > >(tee rebuild.log) 2>&1
M=/vagrant/modules
run() { local vm=$1; shift; echo ">>> [$vm] $*"; vagrant ssh "$vm" -c "$*" || { echo "!!! step failed on $vm: $*"; failed=1; }; }
failed=0

echo "== 1. destroy and recreate the VMs"
vagrant destroy -f
vagrant up || { echo "vagrant up failed"; exit 1; }

echo "== 2. apply each module's solution in dependency order"
run srv1 "sudo bash $M/01-files-and-shell/solution.sh"
run srv1 "sudo bash $M/02-users-and-access/solution.sh"
run srv1 "sudo bash $M/03-processes-and-systemd/solution.sh"
run srv1 "sudo bash $M/04-storage-and-lvm/solution.sh"
run srv1 "sudo bash $M/05-networking/solution.sh"
run cl1  "sudo bash $M/05-networking/solution-client.sh"
run srv1 "sudo bash $M/06-hardening/solution.sh"
run log1 "sudo bash $M/07-services/solution-log1.sh"
run srv1 "sudo bash $M/07-services/solution.sh"
run cl1  "sudo bash $M/07-services/solution-client.sh"
run log1 "sudo bash $M/09-automation/solution-targets.sh || true"
run cl1  "bash $M/09-automation/solution-controller.sh"
run srv1 "sudo bash $M/09-automation/solution-targets.sh"
run log1 "sudo bash $M/09-automation/solution-targets.sh"

echo "== 3. verify everything"
bash scripts/verify-all.sh || failed=1
[ "$failed" -eq 0 ] && echo "REBUILD OK" || echo "REBUILD HAD FAILURES (see above)"
exit "$failed"
