# Preuves d'exécution

Sorties réelles des scripts et commandes qui démontrent les critères de sortie du Projet 2.
Rien n'est écrit ici sans avoir été exécuté sur le cluster.

## Convention
- Un fichier par preuve : `AAAA-MM-JJ-<sujet>.txt` (sortie brute, sans secret ni kubeconfig).
- Première ligne : la commande lancée. Deuxième ligne : la version K3s (`k3s --version`).
- Le résultat est ensuite reporté dans `docs/test-log.md` de `vps-platform-infra`.

## Preuves attendues
| Critère | Commande | Fichier |
|---|---|---|
| Application exposée en HTTPS dans dev, staging, prod | `curl -I https://whoami.<env>.<base>` | `*-https-<env>.txt` |
| Charge au-dessus du quota refusée | `scripts/test-quota.sh` | `*-quota.txt` |
| Compte de service sans accès inter-namespace | `scripts/verify-rbac.sh` | `*-rbac.txt` |
| NetworkPolicy effective | `scripts/test-networkpolicy.sh` | `*-networkpolicy.txt` |
