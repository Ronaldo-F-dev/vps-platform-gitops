# Argo CD et flux de livraison (Projet 3)

## Flux
```mermaid
flowchart LR
  dev[Développeur] -->|commit / PR| app[(demo-service-platform)]
  app -->|GitHub Actions : tests + build| ghcr[(GHCR : image + digest)]
  app -->|PR de config : nouveau tag| cfg[(vps-platform-gitops)]
  cfg -->|pull toutes les 3 min| argo[Argo CD dans K3s]
  argo -->|sync| k3s[Namespaces dev / staging / prod]
  ghcr -->|pull de l'image| k3s
```
La CI n'a AUCUN accès au cluster : elle publie une image et ouvre une pull request sur ce dépôt.
Argo CD, dans le cluster, tire la configuration. Aucun kubeconfig n'est stocké dans GitHub.

## Structure app-of-apps
```
argocd/project.yaml      AppProject : un dépôt, 4 namespaces, seul Namespace en droit cluster
argocd/root.yaml         Application racine (seule appliquée à la main)
argocd/apps/             Une Application par dossier déployé
```
| Application | Source | Synchronisation |
|---|---|---|
| `namespaces` | `clusters/vps/namespaces` | automatique |
| `env-dev`, `env-staging` | `environments/<env>` | automatique (prune + selfHeal) |
| `whoami-dev`, `whoami-staging`, `demo-dev`, `demo-staging` | `apps/whoami/overlays/<env>` | automatique (prune + selfHeal) |
| `env-prod`, `whoami-prod`, `demo-prod` | `environments/prod`, `apps/whoami/overlays/prod`, `apps/demo/overlays/prod` | **manuelle** |

## Promotion
1. dev : tout merge sur `main` qui modifie l'overlay dev est appliqué automatiquement.
2. staging : une pull request modifie l'overlay staging (tag ou digest de l'image) ; le merge vaut validation.
3. prod : même pull request sur l'overlay prod, puis **synchronisation manuelle** dans Argo CD.
Aucune édition directe dans le cluster : `selfHeal` annule toute dérive sur dev et staging.

## Rollback
`git revert` du commit de promotion (pull request), puis synchronisation (manuelle pour prod).
Le rollback est donc un mécanisme Git, pas un `kubectl` manuel.

## Ce que ce dépôt ne contient pas
- Le secret d'accès au dépôt si celui-ci est privé : à créer dans le cluster, jamais dans Git (ADR-005).
- Le mot de passe admin initial d'Argo CD : lu dans le cluster, changé à la première connexion.

## Application de démonstration (`apps/demo`)
Trois composants : `api`, `worker` (service métier) et `redis` (file et résultats, sans volume persistant).
Le code et la CI vivent dans `demo-service-platform`. Le tag et le digest des images sont écrits dans la
section `images:` de chaque overlay, uniquement par la pull request ouverte par la CI. La valeur `bootstrap`
est un marqueur : aucune image n'existe avant la première publication.
Budget par environnement : 256 Mi de limites mémoire pour la démo (plafond 512 Mi, avec `whoami`).
`scripts/check-prod-manifests.sh` contrôle l'absence de Secret en clair et d'image non traçable.
