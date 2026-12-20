# homelab

Single-node [k3s](https://k3s.io) cluster for self-hosted workloads, managed
from a separate controller machine over SSH. Manifests are plain YAML applied
with `kubectl`.

## Requirements

- **Host:** Ubuntu Server 24.04 LTS, 4 GB RAM, 20 GB disk, static LAN IP.
- **Controller:** any machine with `kubectl`, `make`, and SSH key access to the host.
- **Local testing (optional):** Docker, `k3d`, `kubeconform`.

## Version pinning

| Component | Version |
|---|---|
| k3s       | `v1.37.4+k3s1` (local image tag: `v1.37.4-k3s1`) |
| nginx     | `nginx:1.27-alpine` |

Bump versions in `bootstrap/02-install-k3s.sh` and `bootstrap/00-local-test-cluster.sh` together.

## Usage

### Remote host

```
cp .env.example .env            # set HOST_IP, SSH_USER
make bootstrap                  # host prep + k3s install over SSH
make kubeconfig                 # pull kubeconfig, rewrite server IP
export KUBECONFIG=$PWD/kubeconfig
make apply
make status
```

### Adding nodes

The first server runs with embedded etcd, so the cluster can grow to a
3-server HA control plane plus worker agents without re-bootstrapping.

```
make join-server NEW_HOST=192.168.1.11   # control-plane HA (use 1 or 3, not 2)
make join-agent  NEW_HOST=192.168.1.21   # workload capacity
```

See `docs/architecture.md` for the target topology and HA tiers.

### Local cluster (k3d)

```
make lint                       # schema-check manifests
make local-up                   # k3d cluster, switches kubectl context
make apply
curl localhost:30080
make local-down
```

## Layout

```
bootstrap/     Idempotent shell scripts for host prep, install, and local testing.
manifests/     Plain-YAML Kubernetes objects applied with kubectl.
docs/          Architecture notes.
Makefile       Thin wrapper around scripts and kubectl.
```

## Secrets

- Local: `.env` holds `HOST_IP` / `SSH_USER` and is gitignored.
- CI: any secret referenced by a GitHub Actions workflow lives in the
  repo's **Settings → Secrets and variables → Actions**, accessed via
  `${{ secrets.NAME }}`. Never commit secret values to the workflow YAML.

## Scope

In scope: cluster bootstrap, workload manifests, local parity for testing.

Out of scope for now: Helm, GitOps (Flux / Argo CD), Ingress + TLS,
monitoring, log aggregation, CI. Add when a workload needs them.
