#!/usr/bin/env bash
set -euo pipefail

echo "kubectl:"
kubectl version --client

echo
echo "cluster:"
kubectl cluster-info

echo
echo "nodes:"
kubectl get nodes -o wide

