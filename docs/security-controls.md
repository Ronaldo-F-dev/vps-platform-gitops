# Matrice des contrôles de sécurité

Principe : un contrôle démarre en **audit**. Il ne passe en **blocage** qu'après lecture des résultats et
création des exceptions nécessaires. Un contrôle vert n'est pas une garantie de sécurité : il réduit un risque
précis et laisse une trace.

| # | Contrôle | Où | Objectif | Mode | Propriétaire |
|---|---|---|---|---|---|
| 1 | `bandit` | CI `demo-service-platform` (job `security`) | défauts de code Python | blocage (medium+) | développeur |
| 2 | `pip-audit` | CI `demo-service-platform` | CVE dans les dépendances épinglées | blocage | développeur |
| 3 | Checkov Dockerfile | CI `demo-service-platform` (job `iac`) | mauvaises pratiques d'image | audit | développeur |
| 4 | Trivy | CI `demo-service-platform` (job `publish`) | CVE CRITICAL corrigeables de l'image | blocage | développeur |
| 5 | Syft (SBOM SPDX) | CI `demo-service-platform` | inventaire des composants | production d'artefact | développeur |
| 6 | Cosign keyless | CI `demo-service-platform` | origine et intégrité de l'image | production d'artefact | plateforme |
| 7 | Checkov Kubernetes | CI `vps-platform-gitops` | défauts des manifestes (tri : `checkov-triage.md`) | audit | plateforme |
| 8 | Checkov secrets + workflows | CI `vps-platform-infra` | secrets en clair, workflows (pas de cadre Ansible dans Checkov) | audit | plateforme |
| 9 | Kyverno `verify-image-signature` | cluster | image signée par la CI | audit, blocage prévu staging puis prod | plateforme |
| 10 | Kyverno `allowed-registries` | cluster | registres autorisés | audit | plateforme |
| 11 | Kyverno `require-non-root` | cluster | pas d'exécution en root | audit | plateforme |
| 12 | Kyverno `require-resources` | cluster | requests et limits sur les Deployments | audit | plateforme |
| 13 | Kyverno `require-labels` | cluster | étiquettes obligatoires | audit | plateforme |
| 14 | `check-prod-manifests.sh` | dépôt GitOps | pas de Secret en clair, pas d'image non traçable | manuel avant la sync prod | plateforme |

## Passer une politique de l'audit au blocage
1. Lire les rapports : `kubectl get policyreports -A` (ou `clusterpolicyreports`), noter chaque violation.
2. Corriger les manifestes fautifs, ou créer une exception (ci-dessous).
3. Changer `validationActions: [Audit]` en `[Deny]` dans une pull request, d'abord pour staging, puis prod.
4. Tester : un manifeste volontairement fautif doit être refusé, un manifeste conforme accepté.
5. Prévoir le retour arrière : repasser en `[Audit]` par une PR (jamais par `kubectl edit`).

## Exceptions
Toute exception est **écrite, justifiée, attribuée et datée**.
| Où | Format | Exigence |
|---|---|---|
| Trivy | ligne dans `.trivyignore` de `demo-service-platform` | motif, propriétaire, date d'expiration en commentaire |
| Kyverno | `PolicyException` versionnée dans `policies/exceptions/` | motif, propriétaire, expiration en annotation, relue en PR |
| Checkov | commentaire `checkov:skip=ID:motif` dans le fichier | motif obligatoire, revue à chaque trimestre |
Une exception sans expiration n'est pas acceptée. Les exceptions expirées sont supprimées ou renouvelées en PR.

## Limites assumées
- Checkov et Kyverno sont en audit : rien n'est encore bloqué par eux.
- Kyverno ne rescanne pas l'existant (contrôleur de fond désactivé pour la mémoire).
- La signature atteste de l'origine, pas de l'absence de vulnérabilité ni de logique malveillante.
