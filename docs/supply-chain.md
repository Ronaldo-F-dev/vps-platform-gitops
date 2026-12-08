# Chaîne d'approvisionnement : SBOM, signature, vérification

## Ce qui est produit à chaque image publiée
| Artefact | Format | Où le trouver |
|---|---|---|
| Image | OCI, identifiée par son **digest** | `ghcr.io/ronaldo-f-dev/demo-api@sha256:...` |
| Rapport de vulnérabilités | texte Trivy | artefact `trivy-reports-<version>` du run GitHub Actions |
| SBOM | SPDX JSON | artefact `sbom-<composant>-<version>.spdx.json` du run, et attestation attachée à l'image |
| Signature | Cosign keyless | stockée dans GHCR à côté de l'image, entrée dans le journal Rekor |

## Qu'est-ce qu'un SBOM
Un SBOM (Software Bill of Materials) est l'inventaire des composants d'une image : paquets du système, paquets
Python, versions. Format retenu : **SPDX JSON** (standard ouvert, ISO/IEC 5962). Il répond à la question
« cette image contient-elle la bibliothèque X en version Y ? » sans rouvrir l'image, par exemple quand une CVE
est publiée après coup.

### Retrouver un composant
```bash
# 1. Télécharger l'artefact du run (gh run download <id> -n sbom-api-<version>.spdx.json)
jq -r '.packages[] | select(.name|test("flask";"i")) | "\(.name) \(.versionInfo)"' sbom-api-*.spdx.json
```
Ou depuis l'image : `cosign download attestation ghcr.io/ronaldo-f-dev/demo-api@<digest>`.

## Vérifier une signature
```bash
cosign verify ghcr.io/ronaldo-f-dev/demo-api@<digest> \
  --certificate-identity 'https://github.com/Ronaldo-F-dev/demo-service-platform/.github/workflows/ci.yml@refs/heads/main' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```
Réponse positive = l'image a été signée par ce workflow, sur cette branche. Ce que cela NE dit pas : que le
code est sûr. Voir ADR-011 pour le modèle de confiance.

## Comment ça s'enchaîne
```mermaid
flowchart LR
  build[Build + push GHCR] --> trivy[Trivy par digest]
  trivy --> syft[Syft : SBOM]
  syft --> cosign[Cosign : signature + attestation]
  cosign --> pr[PR de promotion]
  pr --> argo[Argo CD]
  argo --> kyverno[Kyverno : vérifie la signature à l'admission]
```
Si un contrôle échoue, aucune PR de promotion n'est ouverte : l'image reste publiée mais n'est jamais déployée.
