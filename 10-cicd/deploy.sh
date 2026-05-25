#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:?usage: ./deploy.sh <image>}"
NAMESPACE="${NAMESPACE:-k8s-lab}"
DEPLOYMENT="${DEPLOYMENT:-webapp}"
CONTAINER="${CONTAINER:-web}"

kubectl apply -f 00-setup/namespace.yaml
kubectl apply -f 02-deployment/deployment.yaml
kubectl apply -f 03-service/service.yaml
kubectl set image "deployment/${DEPLOYMENT}" "${CONTAINER}=${IMAGE}" -n "${NAMESPACE}"
kubectl rollout status "deployment/${DEPLOYMENT}" -n "${NAMESPACE}" --timeout=120s

