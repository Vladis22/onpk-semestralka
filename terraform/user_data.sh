#!/bin/bash
set -euxo pipefail

apt-get update
apt-get install -y docker.io git curl conntrack
usermod -aG docker ubuntu
systemctl enable --now docker

curl -fsSLo /usr/local/bin/minikube https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
chmod +x /usr/local/bin/minikube

KUBECTL_VERSION=$(curl -fsSL https://dl.k8s.io/release/stable.txt)
curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/amd64/kubectl"
chmod +x /usr/local/bin/kubectl

curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

sudo -iu ubuntu bash <<'EOS'
set -euxo pipefail

minikube start --driver=docker --ports=${app_port}:${app_port}

git clone ${repo_url} ~/app
cd ~/app/charts

DB_PASSWORD=$(openssl rand -hex 16)

helm upgrade --install tasklist-mongodb mongodb \
  --namespace tasklist --create-namespace \
  --set auth.password="$DB_PASSWORD" \
  --wait --timeout 10m

helm upgrade --install tasklist-backend backend \
  --namespace tasklist \
  --set image.tag=${app_version} --set appVersion=${app_version} \
  --wait --timeout 10m

helm upgrade --install tasklist-frontend frontend \
  --namespace tasklist \
  --set image.tag=${app_version} --set appVersion=${app_version} \
  --set service.type=NodePort --set service.nodePort=${app_port} \
  --wait --timeout 10m
EOS
