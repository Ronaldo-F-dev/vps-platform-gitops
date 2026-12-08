# Guide : promouvoir, corriger et revenir en arrière

Ce guide explique **quoi faire** et **pourquoi** à chaque étape de la vie d'une version. Règle d'or : on ne
modifie jamais le cluster à la main. Tout passe par un commit relu dans ce dépôt.

## Vue d'ensemble
```mermaid
flowchart LR
  A[Commit dans demo-service-platform] --> B[CI : tests + image GHCR]
  B --> C[PR auto : overlay dev]
  C -->|merge| D[dev : Argo CD synchronise seul]
  D -->|PR manuelle : copier tag + digest| E[staging : synchronise après merge]
  E -->|PR manuelle| F[prod : OutOfSync]
  F -->|clic Sync, validation explicite| G[prod en production]
```

## 1. Version vers dev (automatique)
1. Un merge sur `main` de `demo-service-platform` déclenche la CI.
2. La CI ouvre une PR `chore(dev): release demo sha-xxxxxxx` sur ce dépôt.
3. Relire le diff (seules les lignes `newTag` et `digest` de dev changent), puis merger.
4. Argo CD détecte le commit (toutes les 3 minutes) et synchronise `demo-dev`.

## 2. Promotion vers staging (pull request)
1. Créer une branche. Dans `apps/demo/overlays/dev/kustomization.yaml`, repérer `newTag` et `digest`.
2. Copier ces deux valeurs, pour `demo-api` ET `demo-worker`, dans `apps/demo/overlays/staging/kustomization.yaml`.
3. Ouvrir une PR `chore(staging): promote demo sha-xxxxxxx`, relire, merger. Argo CD synchronise `demo-staging`.
Pourquoi copier plutôt que reconstruire : staging reçoit **exactement** l'image testée sur dev (même digest).

## 3. Promotion vers prod (pull request + validation explicite)
1. Même copie vers `apps/demo/overlays/prod/kustomization.yaml`, via PR.
2. Après le merge, `demo-prod` passe `OutOfSync` : rien n'est déployé.
3. Contrôler : `scripts/check-prod-manifests.sh` doit afficher `OK` (digests présents, aucun secret).
4. Dans Argo CD, ouvrir `demo-prod`, vérifier le diff, cliquer **Sync**. C'est la validation explicite.

## 4. Dérive : ce qu'Argo CD corrige
Sur dev et staging, `selfHeal` est actif. Test à faire : `kubectl -n dev scale deploy/api --replicas=3`.
Argo CD affiche `OutOfSync` puis remet 1 réplica sans intervention. Sur prod (sync manuelle), la dérive est
**signalée** mais pas corrigée tant que personne ne synchronise : c'est volontaire.
Capturer la sortie dans `docs/evidence/` (critère 51).

## 5. Rollback
1. Identifier le commit de promotion fautif : `git log -- apps/demo/overlays/prod`.
2. `git revert <commit>` dans une PR, merger.
3. Synchroniser `demo-prod` dans Argo CD (manuel).
Aucune ressource n'est éditée à la main (critère 52). Le rollback d'une version est donc un historique Git
auditable, pas une action perdue dans une session `kubectl`.

## Pièges courants
| Piège | Pourquoi c'est un problème | Parade |
|---|---|---|
| Copier le tag sans le digest | le tag peut être déplacé | toujours copier les deux |
| Éditer prod dans l'interface Argo CD | changement non versionné | passer par une PR |
| Oublier `worker` | api et worker sur des versions différentes | promouvoir les deux ensemble |
| Prod encore sur `bootstrap` | aucune image n'existe | promouvoir une vraie version d'abord |
