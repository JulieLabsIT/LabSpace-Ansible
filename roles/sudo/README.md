# Rôle sudo — PAM-RSSH

Le rôle installe une bibliothèque PAM-RSSH versionnée, prépare les clés publiques autorisées pour chaque compte et peut ajouter le module à la pile PAM de sudo. Le précontrôle réserve ce déploiement aux hôtes du groupe `lan` de la famille Debian, hors du groupe `vps`, sur une architecture correspondant à l'artefact.

| Variable | Effet |
| --- | --- |
| `sudo_pam_rssh_enabled` | Active les contrôles, l'installation du module et la configuration des clés. Désactivée par défaut. |
| `sudo_pam_rssh_activate` | Ajoute le module à `/etc/pam.d/sudo` avant `common-auth` lorsque le rôle est activé. Désactivée par défaut. |
| `sudo_pam_rssh_artifact`, `sudo_pam_rssh_sha256` | Chemin absolu du fichier sur le contrôleur et empreinte attendue au format hexadécimal minuscule. |
| `sudo_pam_rssh_version`, `sudo_pam_rssh_architecture` | Version et architecture de la bibliothèque. Les valeurs par défaut sont `"4"` et `x86_64`. |
| `sudo_pam_rssh_accounts` | Comptes et clés publiques dédiées à l'authentification sudo. |

Le retour à `false` des options suspend les interventions correspondantes du rôle. Pour restaurer une configuration PAM déjà modifiée, utilise la sauvegarde du fichier et vérifie l'élévation depuis un accès d'administration indépendant.

L'essai local sur Aetherion v2 a été consigné comme fonctionnel pour PAM-RSSH. Le [guide de session sudo Ansible](../../docs/howto/session-sudo-ansible.md) décrit le rôle complémentaire `pre-ansible-sudo`. La [roadmap](../../ROADMAP.md#phase-7--aetherion-v2) suit la validation de la chaîne et le futur découpage des playbooks.
