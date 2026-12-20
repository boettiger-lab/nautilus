#!/bin/bash
NS=espm-157
kubectl delete deployment titiler -n $NS
kubectl delete svc titiler -n $NS
kubectl delete ingress titiler -n $NS
kubectl delete configmap titiler-nginx-config -n $NS
