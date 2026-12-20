#!/bin/bash
# Apply the TiTiler service in namespace espm-157. Run from this directory.
# Order matters: the cache must be ready before the titiler Service points at it.
set -euo pipefail
NS=espm-157

# nginx config; restart the cache if it changed (the cache itself is kept on its volume)
if kubectl create configmap titiler-nginx-config --from-file=nginx.conf -n $NS \
     --dry-run=client -o yaml | kubectl diff -n $NS -f - >/dev/null; then
  CONF_CHANGED=no
else
  CONF_CHANGED=yes
  kubectl create configmap titiler-nginx-config --from-file=nginx.conf \
    -n $NS --dry-run=client -o yaml | kubectl apply -n $NS -f -
fi

# 1. The Service the cache forwards misses to
kubectl apply -f backend-service.yaml -n $NS

# 2. The shared cache, ready before any traffic reaches it
kubectl apply -f cache.yaml -n $NS
if [ "$CONF_CHANGED" = yes ]; then
  kubectl rollout restart deployment/tile-cache -n $NS
fi
kubectl rollout status deployment/tile-cache -n $NS --timeout=10m

# 3. Point the titiler Service (and so the Ingress) at the cache
kubectl apply -f service.yaml -n $NS
kubectl apply -f ingress.yaml -n $NS

# 4. TiTiler replicas
kubectl apply -f deployment.yaml -n $NS
kubectl rollout status deployment/titiler -n $NS --timeout=10m
kubectl get pods -n $NS -l 'k8s-app in (titiler,tile-cache)' -o wide
