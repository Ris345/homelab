# Architecture

Five layers, bottom-up. Each layer only knows about the one below it.

## 1. Hardware
A laptop. CPU, RAM, SSD, a NIC on your LAN. In AWS this layer is the EC2
instance hardware you never see — here it's a physical box you can reboot
by hand.

## 2. OS — Ubuntu Server 24.04 LTS
Kernel, systemd, apt, SSH, ufw. `01-prepare-host.sh` hardens this layer:
disables swap (kubelet requirement), enables ufw, locks SSH to keys only.
In EKS this is the AMI running on each worker node; you normally don't
touch it.

## 3. k3s — the Kubernetes distribution
Single binary that runs the control plane (api-server, scheduler,
controller-manager, etcd-replacement SQLite) and the node agent (kubelet,
containerd, flannel CNI, Traefik ingress, CoreDNS) in one process.
`02-install-k3s.sh` installs it at a pinned version.

EKS analogy: the **control plane** is what AWS runs for you behind the
`https://...eks.amazonaws.com` endpoint. On k3s you run it yourself on
port 6443, and `kubectl` talks to it using the kubeconfig you fetched.

## 4. Cluster primitives
Namespace, Deployment, ReplicaSet, Pod, Service, ConfigMap, Secret.
These are identical on k3s and EKS — that's the whole point of the
Kubernetes API. Anything you learn here transfers.

## 5. Workloads
Your apps, declared as YAML under `manifests/`. `make apply` reconciles
cluster state toward those files. Later this is where GitOps hooks in.

## Node roles and target topology

k3s nodes come in two roles. You pick a role per machine at install time.

| Role    | Runs | How to install |
|---------|------|----------------|
| server (first)       | API server, scheduler, controller-manager, embedded etcd, kubelet, workloads | `02-install-k3s.sh` (uses `--cluster-init`) |
| server (joining)     | Same as above; joins etcd quorum                                             | `04-join-server.sh` |
| agent                | kubelet + workloads only — no control plane                                  | `05-join-agent.sh` |

**Target topology for failure tolerance:**

```
     +-----------+   +-----------+   +-----------+
     | server 1  |   | server 2  |   | server 3  |    etcd quorum (3 nodes)
     +-----+-----+   +-----+-----+   +-----+-----+    tolerates 1 failure
           \               |               /
            \______________|______________/
                           |
                   +-------+-------+
                   |   agents...   |   schedulable workload capacity
                   +---------------+
```

Two tiers of HA, which you add independently:

- **Workload HA** — one server + ≥2 agents. If an agent dies, the control
  plane reschedules its pods onto surviving nodes. Simple and cheap; the
  control plane is still a single point of failure.
- **Control-plane HA** — three servers running embedded etcd. The cluster
  API stays up if any one server dies. Requires an **odd** number of
  servers (etcd needs a majority for quorum) and **low-latency network**
  between them (wired ethernet, not WiFi).

A single stable API endpoint across three servers normally comes from a
TCP load balancer or virtual IP (keepalived) in front of `:6443`. Until
that's set up, the kubeconfig can point at any one server address.

## Mapping k3s → EKS

| Concern         | k3s (this repo)                | EKS                           |
|-----------------|--------------------------------|-------------------------------|
| Control plane   | k3s server on the laptop       | Managed by AWS                |
| Node pool       | The laptop itself              | Managed node group / Fargate  |
| Datastore       | Embedded SQLite                | Managed etcd                  |
| CNI             | flannel (bundled)              | VPC CNI (default) or Cilium   |
| Ingress         | Traefik (bundled)              | ALB / NLB via controller      |
| Storage         | local-path-provisioner         | EBS CSI driver                |
| LoadBalancer    | klipper-lb (bundled)           | AWS LB via cloud-controller   |
| Auth to API     | kubeconfig with client cert    | IAM → aws-iam-authenticator   |

The workload YAML is the same across both. The infra plumbing differs.
