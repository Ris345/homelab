#!/usr/bin/env bash
# Join an additional server (control-plane) node to the existing cluster.
# Runs on the new node. Required env:
#   K3S_URL   - https://<first-server-ip>:6443
#   K3S_TOKEN - node-token from the first server
# Three servers total gives you a quorum-based (HA) control plane, so the
# cluster API stays reachable if one server dies. Use an odd number of
# servers (1, 3, 5) — etcd needs a majority for quorum.

set -euo pipefail

K3S_VERSION="v1.37.4+k3s1"
: "${K3S_URL:?K3S_URL must be set (https://<first-server-ip>:6443)}"
: "${K3S_TOKEN:?K3S_TOKEN must be set (from the first server's node-token)}"

# `server --server <url>` joins as another control-plane node. The token
# authenticates the join; etcd membership is negotiated automatically.
curl -sfL https://get.k3s.io | \
    INSTALL_K3S_VERSION="${K3S_VERSION}" \
    K3S_URL="${K3S_URL}" \
    K3S_TOKEN="${K3S_TOKEN}" \
    INSTALL_K3S_EXEC="server --write-kubeconfig-mode=644" \
    sh -

sudo systemctl is-active --quiet k3s
echo "Joined as server. Verify from the controller: kubectl get nodes"
