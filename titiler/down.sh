#!/bin/bash
# Removes the TiTiler service. The tile-cache volume is kept; delete the
# PersistentVolumeClaim tile-cache separately to discard the cache.
NS=espm-157
kubectl delete ingress titiler -n $NS
kubectl delete svc titiler titiler-backend -n $NS
kubectl delete deployment titiler tile-cache -n $NS
kubectl delete configmap titiler-nginx-config titiler-code -n $NS
