# Structure du dépôt

```
clusters/vps/namespaces/   Namespaces platform, dev, staging, prod
environments/base/         ServiceAccounts, RoleBindings, NetworkPolicies communs
environments/<env>/        Quota et LimitRange de l'environnement (+ base)
argocd/                    Projet Argo CD, application racine, Applications enfants
platform/                  Argo CD (chart), Traefik (limites), cert-manager (chart + ClusterIssuers), LimitRange
apps/whoami/               Application minimale : base + overlays dev / staging / prod
scripts/                   Validation hors cluster et preuves (RBAC, quota, NetworkPolicy)
tests/                     Manifests de test volontairement refusés
docs/                      Nommage, matrice d'accès, limites d'isolation, amorçage
```

## Préparation pour Argo CD (Projet 3)
- Chaque dossier racine correspondra à une `Application` Argo CD (app-of-apps) : `clusters/vps/namespaces`,
  `environments/*`, `platform/*`, `apps/whoami/overlays/*`.
- Les overlays Kustomize `dev` / `staging` / `prod` sont déjà la forme attendue pour des promotions par
  pull request.
- Projet 2 : application manuelle (`bootstrap.md`). Projet 3 : `argocd/` reprend ces dossiers (`docs/argocd.md`).
