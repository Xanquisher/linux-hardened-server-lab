#!/usr/bin/env bash
# Run on cl1 (the "control node"), as the vagrant user (NOT sudo): installs Ansible and creates an SSH key.
set -e
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ansible-core >/dev/null
[ -f ~/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519
mkdir -p /vagrant/.shared && cp ~/.ssh/id_ed25519.pub /vagrant/.shared/cl1.pub
ansible --version | head -1
