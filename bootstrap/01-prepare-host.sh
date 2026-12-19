#!/usr/bin/env bash
# Prepare a fresh Ubuntu Server host for k3s: updates, swap off, firewall, SSH.
# Idempotent — re-running is a no-op once the host is in the desired state.
# Runs on the host (piped in via `ssh ... bash -s`), not on the Mac.

set -euo pipefail

# --- package updates -------------------------------------------------------
# Keep the base system current before layering anything on top.
sudo apt-get update -y
sudo apt-get upgrade -y
sudo apt-get install -y curl ufw

# --- disable swap ----------------------------------------------------------
# The kubelet refuses to run with swap enabled by default; turning it off
# system-wide is simpler than configuring the kubelet to tolerate it.
sudo swapoff -a
sudo sed -i.bak '/\sswap\s/s/^/#/' /etc/fstab

# --- firewall --------------------------------------------------------------
# Deny by default, allow SSH + k3s API, and allow intra-cluster traffic on
# the default k3s pod (10.42.0.0/16) and service (10.43.0.0/16) CIDRs so
# pods and the API server can reach each other.
sudo ufw --force reset
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp         # SSH
sudo ufw allow 6443/tcp       # k3s API server
sudo ufw allow from 10.42.0.0/16
sudo ufw allow from 10.43.0.0/16
sudo ufw --force enable

# --- SSH hardening ---------------------------------------------------------
# Keep key-based auth only. Assumes your pubkey is already in authorized_keys
# (set during Ubuntu Server install) — this script does NOT add keys.
SSHD=/etc/ssh/sshd_config
sudo sed -i.bak \
    -e 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' \
    -e 's/^#\?PermitRootLogin.*/PermitRootLogin no/' \
    -e 's/^#\?ChallengeResponseAuthentication.*/ChallengeResponseAuthentication no/' \
    "$SSHD"
sudo systemctl restart ssh

echo "Host prepared."
