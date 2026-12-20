#!/bin/bash
# Apply titiler-stacapi in namespace espm-157. Run from this directory.
# Its tiles are served through the shared cache in ../titiler: apply that
# afterwards (../titiler/up.sh), since its nginx.conf names this Service.
set -euo pipefail
NS=espm-157
kubectl apply -f deployment.yaml -n $NS
kubectl rollout status deployment/titiler-stacapi -n $NS --timeout=10m
kubectl apply -f ingress.yaml -n $NS
kubectl get pods -n $NS -l k8s-app=titiler-stacapi -o wide
