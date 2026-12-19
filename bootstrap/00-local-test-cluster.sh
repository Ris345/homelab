#!/usr/bin/env bash
# Spin up a throwaway k3d cluster on this machine for testing manifests
# before the real Ubuntu laptop exists. k3d runs the same k3s distro inside
# Docker, so behaviour closely matches the eventual single-node host.
# Idempotent: re-running with the cluster already up is a no-op.

set -euo pipefail

CLUSTER_NAME="homelab"
# k3d uses Docker image tags, which can't contain `+`, so the upstream
# k3s tag `v1.37.4+k3s1` is published as `v1.37.4-k3s1`. Keep these in
# sync with the version pinned in 02-install-k3s.sh.
K3S_IMAGE="rancher/k3s:v1.37.4-k3s1"

command -v k3d >/dev/null || { echo "k3d not installed — brew install k3d"; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker is not running"; exit 1; }

if k3d cluster list | awk 'NR>1 {print $1}' | grep -qx "$CLUSTER_NAME"; then
    echo "Cluster '$CLUSTER_NAME' already exists — skipping create."
else
    # Map NodePort 30080 from the k3d server node to localhost so the
    # nginx Service in manifests/base/ is reachable at http://localhost:30080.
    k3d cluster create "$CLUSTER_NAME" \
        --image "$K3S_IMAGE" \
        --port "30080:30080@server:0" \
        --wait
fi

# Merge the cluster's kubeconfig into the default context so `kubectl`
# just works. The remote-host flow uses ./kubeconfig instead; the two
# paths don't collide.
k3d kubeconfig merge "$CLUSTER_NAME" --kubeconfig-switch-context
kubectl wait --for=condition=Ready node --all --timeout=120s

echo "Local cluster '$CLUSTER_NAME' ready. Current context: $(kubectl config current-context)"
