# Tri du premier rapport Checkov (2026-12-08)

Premier passage sur ce dépôt : **453 contrôles réussis, 51 en échec**, en mode audit. Tout échec n'est pas un
défaut : le tri ci-dessous distingue le réel du faux positif et dit qui s'en occupe.

| Règle | Nb | Verdict | Décision |
|---|---|---|---|
| CKV_K8S_21 namespace `default` | 21 | **Faux positif** : les manifestes de base n'ont pas de `namespace`, c'est l'overlay Kustomize qui le pose. Checkov lit les fichiers bruts. | Pas de correction. À exclure en blocage (`--skip-check`), motif écrit. |
| CKV_K8S_43 image sans digest | 5 | **Réel, partiel** : les images de l'application reçoivent leur digest de l'overlay (PR de la CI). `redis` et `whoami` n'ont qu'un tag. | À traiter : épingler `redis` et `whoami` par digest avant le blocage en prod. |
| CKV_K8S_38 jeton de compte de service | 5 | **Réel, corrigé** | `automountServiceAccountToken: false` ajouté aux pods. |
| CKV_K8S_8 / _9 sondes liveness / readiness | 5 | **Réel, partiellement corrigé** | Liveness Redis ajoutée. Le worker n'écoute aucun port : sonde par commande à étudier au Projet 5. |
| CKV_K8S_15 / _14 politique de pull, tag | 5 | **Faux positif** pour les images de l'application : le nom logique `demo-api` est remplacé par l'overlay. | À reconfirmer sur le rendu final (Kustomize). |
| CKV_K8S_40 UID élevé | 2 | **Réel, accepté** : Redis tourne en UID 999 (utilisateur de l'image officielle). | Exception : motif « UID de l'image officielle », revue trimestrielle. |
| CKV_K8S_20/22/23/28/29/30/31/37 contexte de sécurité | 8 | **Faux positif probable** : ces champs sont posés, mais pas dans le fichier que Checkov a signalé (ex. l'objet de test `tests/quota-exceed.yaml`, volontairement non conforme). | Vérifier fichier par fichier avant d'ajouter une exception. |

## Ce que cela montre
- Un score brut (51 échecs) ne dit rien sans tri : la moitié est du bruit de lecture des fichiers bruts.
- Les corrections réelles sont petites et vérifiables ; les exceptions sont écrites avec leur motif.
- Le contrôle reste en **audit** tant que le rendu Kustomize n'est pas scanné (étape suivante : `checkov` sur la sortie
  de `kubectl kustomize`, qui supprime les faux positifs des lignes 21, 14 et 15).
