#!/bin/bash
set -e
cd "$(dirname "$0")"

kubectl apply -f https://infra.tekton.dev/tekton-releases/pipeline/previous/v1.17.1/release.yaml
kubectl -n tekton-pipelines wait --for=condition=Ready pods --all --timeout=300s

kubectl apply -f https://raw.githubusercontent.com/tektoncd/catalog/main/task/git-clone/0.9/git-clone.yaml
kubectl apply -f https://raw.githubusercontent.com/tektoncd/catalog/main/task/buildah/0.9/buildah.yaml

kubectl apply -f 01-rbac.yaml
kubectl apply -f 02-pipeline.yaml
