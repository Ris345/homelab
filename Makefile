# Make targets are thin wrappers around the bootstrap scripts and kubectl.
# Using make keeps the surface area small and documents the workflow.

SHELL := /bin/bash
.ONESHELL:
.SHELLFLAGS := -euo pipefail -c

# Load .env if present so HOST_IP / SSH_USER are available to targets.
ifneq (,$(wildcard .env))
    include .env
    export
endif

SSH_TARGET := $(SSH_USER)@$(HOST_IP)

.PHONY: bootstrap kubeconfig apply status teardown local-up local-down lint join-server join-agent

bootstrap: ## Prepare the host and install k3s (runs scripts over SSH)
	@test -n "$(HOST_IP)" || (echo "HOST_IP not set — copy .env.example to .env" && exit 1)
	ssh $(SSH_TARGET) 'bash -s' < bootstrap/01-prepare-host.sh
	ssh $(SSH_TARGET) 'bash -s' < bootstrap/02-install-k3s.sh

kubeconfig: ## Fetch kubeconfig to ./kubeconfig with the server IP rewritten
	bash bootstrap/03-fetch-kubeconfig.sh

apply: ## Apply the sample manifests under manifests/base/
	kubectl apply -f manifests/base/

status: ## Show node, pod and service status
	kubectl get nodes -o wide
	kubectl get pods -A
	kubectl get svc -A

teardown: ## Uninstall k3s on the host (destroys the cluster, keeps the OS)
	ssh $(SSH_TARGET) 'sudo /usr/local/bin/k3s-uninstall.sh || true'

# --- Adding nodes ---------------------------------------------------------
# Both targets require NEW_HOST on the command line, e.g.
#   make join-agent NEW_HOST=192.168.1.21
# The node-token is fetched from the first server over SSH, then the join
# script is piped to the new host. SSH_USER is assumed identical on both.

K3S_URL := https://$(HOST_IP):6443
FETCH_TOKEN := ssh $(SSH_TARGET) 'sudo cat /var/lib/rancher/k3s/server/node-token'

join-server: ## Join another server node (control-plane HA). Requires NEW_HOST=<ip>
	@test -n "$(NEW_HOST)" || (echo "NEW_HOST not set" && exit 1)
	@token=$$($(FETCH_TOKEN)) && \
		ssh $(SSH_USER)@$(NEW_HOST) "K3S_URL='$(K3S_URL)' K3S_TOKEN='$$token' bash -s" \
		< bootstrap/04-join-server.sh

join-agent: ## Join a worker node (workload HA). Requires NEW_HOST=<ip>
	@test -n "$(NEW_HOST)" || (echo "NEW_HOST not set" && exit 1)
	@token=$$($(FETCH_TOKEN)) && \
		ssh $(SSH_USER)@$(NEW_HOST) "K3S_URL='$(K3S_URL)' K3S_TOKEN='$$token' bash -s" \
		< bootstrap/05-join-agent.sh

# --- Local testing (k3d on this machine) ----------------------------------
# These targets are independent of HOST_IP / SSH_USER. They let you validate
# manifests against a real cluster without touching the remote host.

local-up: ## Create a local k3d cluster matching the pinned k3s version
	bash bootstrap/00-local-test-cluster.sh

local-down: ## Delete the local k3d cluster
	k3d cluster delete homelab

lint: ## Validate manifest YAML against the Kubernetes schema (no cluster needed)
	kubeconform -strict -summary -schema-location default manifests/base/
