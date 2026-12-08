#!/usr/bin/env bash
# Critère de sortie du Projet 3 : les manifestes prod ne contiennent ni secret en clair ni image non traçable.
# Règles : aucune ressource Secret ; aucune image sans tag ni en `latest` ; images de l'application épinglées
# par digest (la CI les écrit lors de la promotion). Échoue tant que prod n'a pas reçu une vraie version.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
for dir in apps/demo/overlays/prod apps/whoami/overlays/prod; do
  rendered=$(kubectl kustomize "$dir")
  if grep -q '^kind: Secret' <<<"$rendered"; then
    echo "FAIL $dir : ressource Secret en clair"; fail=1
  fi
  while read -r image; do
    case "$image" in
      *:latest|*:bootstrap) echo "FAIL $dir : image non traçable $image"; fail=1 ;;
      ghcr.io/ronaldo-f-dev/*)
        [[ "$image" == *@sha256:* ]] || { echo "FAIL $dir : digest manquant $image"; fail=1; } ;;
      *:*) ;;
      *) echo "FAIL $dir : image sans tag $image"; fail=1 ;;
    esac
  done < <(awk '$1 == "image:" {print $2}' <<<"$rendered" | sort -u)
  [ "$fail" -eq 0 ] && echo "OK  $dir"
done
exit "$fail"
