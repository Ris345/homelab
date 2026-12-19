#!/usr/bin/env bash
# Pull the k3s-generated kubeconfig to the Mac and rewrite its server URL.
# k3s writes `server: https://127.0.0.1:6443`, which only works on the host;
# we swap in the LAN IP so kubectl on the Mac can reach the API server.
# Runs on the Mac, not the host.

set -euo pipefail

# Load HOST_IP and SSH_USER from .env in the repo root.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"
# shellcheck disable=SC1091
source "$REPO_ROOT/.env"

: "${HOST_IP:?HOST_IP must be set in .env}"
: "${SSH_USER:?SSH_USER must be set in .env}"

OUT="$REPO_ROOT/kubeconfig"

scp "${SSH_USER}@${HOST_IP}:/etc/rancher/k3s/k3s.yaml" "$OUT"
# Portable in-place edit (GNU and BSD sed both accept `-i.bak`).
sed -i.bak "s/127\.0\.0\.1/${HOST_IP}/g" "$OUT"
rm -f "${OUT}.bak"
chmod 600 "$OUT"

echo "Wrote $OUT — run: export KUBECONFIG=$OUT"
