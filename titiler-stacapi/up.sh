#!/bin/bash
# Apply titiler-stacapi in namespace espm-157. Run from this directory.
# Its tiles are served through the shared cache in ../titiler: apply that
# afterwards (../titiler/up.sh), since its nginx.conf names this Service.
set -euo pipefail
NS=espm-157
# stacapi_earthsearch.py; restart the pods if it changed (they read it at start)
if kubectl create configmap titiler-stacapi-code --from-file=stacapi_earthsearch.py -n $NS \
     --dry-run=client -o yaml | kubectl diff -n $NS -f - >/dev/null; then
  CODE_CHANGED=no
else
  CODE_CHANGED=yes
  kubectl create configmap titiler-stacapi-code --from-file=stacapi_earthsearch.py \
    -n $NS --dry-run=client -o yaml | kubectl apply -n $NS -f -
fi
kubectl apply -f deployment.yaml -n $NS
if [ "$CODE_CHANGED" = yes ] && kubectl diff -n $NS -f deployment.yaml >/dev/null; then
  kubectl rollout restart deployment/titiler-stacapi -n $NS
fi
kubectl rollout status deployment/titiler-stacapi -n $NS --timeout=10m
kubectl apply -f ingress.yaml -n $NS
kubectl get pods -n $NS -l k8s-app=titiler-stacapi -o wide
