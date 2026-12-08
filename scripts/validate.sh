#!/usr/bin/env bash
# Vérifie hors cluster que tous les kustomizations se construisent (aucun accès au cluster requis).
set -euo pipefail
cd "$(dirname "$0")/.."

dirs=(
  clusters/vps/namespaces
  argocd/apps
  policies
  environments/dev environments/staging environments/prod
  apps/whoami/overlays/dev apps/whoami/overlays/staging apps/whoami/overlays/prod
  apps/demo/overlays/dev apps/demo/overlays/staging apps/demo/overlays/prod
)

for d in "${dirs[@]}"; do
  kubectl kustomize "$d" > /dev/null
  echo "OK  $d"
done
