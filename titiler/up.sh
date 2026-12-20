#!/bin/bash
# Apply the TiTiler service in namespace espm-157. Run from this directory.
set -euo pipefail
NS=espm-157

kubectl create configmap titiler-nginx-config --from-file=nginx.conf \
  -n $NS --dry-run=client -o yaml | kubectl apply -n $NS -f -
kubectl apply -f service.yaml -n $NS
kubectl apply -f ingress.yaml -n $NS
kubectl apply -f deployment.yaml -n $NS

# The pods read nginx.conf only at start, so restart them if it changed
kubectl rollout restart deployment/titiler -n $NS
kubectl rollout status deployment/titiler -n $NS
kubectl get pods -n $NS -l k8s-app=titiler -o wide
