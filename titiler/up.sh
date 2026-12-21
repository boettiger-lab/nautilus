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
kubectl rollout status deployment/tile-cache -n $NS --timeout=10m

# A running cache picks up a changed nginx.conf by reloading in place (no
# downtime, cache kept). Wait for the ConfigMap to reach the pod, test the
# config, then reload; a config that fails the test is never loaded.
if [ "$CONF_CHANGED" = yes ]; then
  WANT=$(sha256sum nginx.conf | cut -d' ' -f1)
  for i in $(seq 60); do
    HAVE=$(kubectl exec -n $NS deploy/tile-cache -c nginx -- sha256sum /etc/nginx/tiles/nginx.conf | cut -d' ' -f1)
    [ "$HAVE" = "$WANT" ] && break
    sleep 5
  done
  [ "$HAVE" = "$WANT" ] || { echo "nginx.conf did not reach the cache pod" >&2; exit 1; }
  kubectl exec -n $NS deploy/tile-cache -c nginx -- nginx -t -c /etc/nginx/tiles/nginx.conf
  kubectl exec -n $NS deploy/tile-cache -c nginx -- nginx -s reload -c /etc/nginx/tiles/nginx.conf
fi

# colormaps_bucket.py; restart TiTiler if it changed (the pods read it at start)
if kubectl create configmap titiler-code --from-file=colormaps_bucket.py -n $NS \
     --dry-run=client -o yaml | kubectl diff -n $NS -f - >/dev/null; then
  CODE_CHANGED=no
else
  CODE_CHANGED=yes
  kubectl create configmap titiler-code --from-file=colormaps_bucket.py \
    -n $NS --dry-run=client -o yaml | kubectl apply -n $NS -f -
fi

# 3. Point the titiler Service (and so the Ingress) at the cache
kubectl apply -f service.yaml -n $NS
kubectl apply -f ingress.yaml -n $NS

# 4. TiTiler replicas
if [ "$CODE_CHANGED" = yes ] && kubectl diff -n $NS -f deployment.yaml >/dev/null; then
  kubectl rollout restart deployment/titiler -n $NS
else
  kubectl apply -f deployment.yaml -n $NS
fi
kubectl rollout status deployment/titiler -n $NS --timeout=10m
kubectl get pods -n $NS -l 'k8s-app in (titiler,tile-cache)' -o wide
