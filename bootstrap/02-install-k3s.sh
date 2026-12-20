#!/usr/bin/env bash
# Install a single-node k3s "server" at a pinned version.
# Pinning the version keeps re-installs reproducible — matches the EKS habit
# of pinning the control-plane minor version rather than tracking "latest".
# Idempotent: the official installer skips work when the right version is up.

set -euo pipefail

# Pinned to the current k3s stable release at repo creation time.
# To bump: check https://github.com/k3s-io/k3s/releases/latest and update here.
K3S_VERSION="v1.37.4+k3s1"

# --cluster-init switches the datastore from the default SQLite to an
# embedded etcd, which is a prerequisite for ever adding a second server
# node later (SQLite can't be clustered). Costs nothing while single-node
# and keeps the HA path open.
# --write-kubeconfig-mode=644 makes /etc/rancher/k3s/k3s.yaml readable by
# the ssh user so 03-fetch-kubeconfig.sh can scp it without sudo gymnastics.
curl -sfL https://get.k3s.io | \
    INSTALL_K3S_VERSION="${K3S_VERSION}" \
    INSTALL_K3S_EXEC="server --cluster-init --write-kubeconfig-mode=644" \
    sh -

# Wait for the API to become ready before declaring success.
sudo systemctl is-active --quiet k3s
sudo k3s kubectl wait --for=condition=Ready node --all --timeout=120s

echo "k3s ${K3S_VERSION} installed."
