# homelab

Single-node Kubernetes homelab on a laptop running Ubuntu Server LTS, using
[k3s](https://k3s.io) — a lightweight, CNCF-conformant Kubernetes distribution.

The goal is to learn Kubernetes end-to-end on real hardware, with a workflow
that mirrors a managed cluster (like EKS) once you reach the workload layer.

## Host requirements

- A spare laptop with Ubuntu Server 24.04 LTS freshly installed
- Static LAN IP (set via your router's DHCP reservation, not on the host)
- SSH access with a public key already in `~/.ssh/authorized_keys`
- At least 4 GB RAM, 20 GB disk, x86_64 or arm64 CPU

## Two workflows: local test vs. real host

The repo supports both. The same `manifests/base/` YAML applies to either —
only the cluster underneath differs.

### A) Local test (this machine, k3d in Docker)

Use this to validate manifests before the Ubuntu laptop exists. Requires
Docker (Desktop / OrbStack / colima), `k3d`, and `kubeconform`:

```
brew install k3d kubeconform
make lint          # schema-check YAML, no cluster needed
make local-up      # k3d cluster pinned to the same k3s version
make status
make apply
curl localhost:30080
make local-down
```

### B) Real host (future Ubuntu laptop over SSH)

1. Copy `.env.example` to `.env` and fill in `HOST_IP` and `SSH_USER`.
2. `make bootstrap` — SSHes to the host and runs the prepare + install scripts.
3. `make kubeconfig` — pulls `/etc/rancher/k3s/k3s.yaml` to `./kubeconfig` and
   rewrites the server address from `127.0.0.1` to `HOST_IP`.
4. `export KUBECONFIG=$PWD/kubeconfig && make status` — verify the node is Ready.
5. `make apply` — apply the sample `manifests/base/` (namespace + nginx).

## Later phases (not in this repo yet)

- Helm for packaged apps
- GitOps (Flux or ArgoCD) so `git push` = deploy
- Monitoring (Prometheus + Grafana) and log aggregation
- CI for manifest linting (kubeconform, kube-linter)
- Ingress + TLS (Traefik ships with k3s; add cert-manager later)

Keep this repo minimal until you've internalised the core objects.
