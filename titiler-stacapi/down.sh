#!/bin/bash
NS=espm-157
kubectl delete ingress titiler-stac -n $NS
kubectl delete svc titiler-stacapi -n $NS
kubectl delete deployment titiler-stacapi -n $NS
kubectl delete configmap titiler-stacapi-code -n $NS
