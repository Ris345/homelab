# manifests

Plain YAML, applied with `kubectl apply -f`. No Helm, no Kustomize yet — the
point is to read the raw objects until they feel familiar.

- `base/` — minimum viable workload: a namespace, a Deployment, a Service.

Apply with `make apply` from the repo root. Inspect with:

```
kubectl -n homelab get deploy,pod,svc
kubectl -n homelab describe deploy nginx
```
