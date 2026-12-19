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
