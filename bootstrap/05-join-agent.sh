#!/usr/bin/env bash
# Join a worker (agent) node to the cluster. Runs on the new node.
# Agents run workloads but not the control plane — adding them gives you
# workload HA (pods reschedule off a failed agent) without affecting
# control-plane quorum. Required env:
#   K3S_URL   - https://<first-server-ip>:6443
#   K3S_TOKEN - node-token from a server

set -euo pipefail

K3S_VERSION="v1.37.4+k3s1"
: "${K3S_URL:?K3S_URL must be set}"
: "${K3S_TOKEN:?K3S_TOKEN must be set}"

# No INSTALL_K3S_EXEC => defaults to `agent` mode when K3S_URL is set.
curl -sfL https://get.k3s.io | \
    INSTALL_K3S_VERSION="${K3S_VERSION}" \
    K3S_URL="${K3S_URL}" \
    K3S_TOKEN="${K3S_TOKEN}" \
    sh -

sudo systemctl is-active --quiet k3s-agent
echo "Joined as agent. Verify from the controller: kubectl get nodes"
