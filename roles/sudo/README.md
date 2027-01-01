## Feuille de route — Session d'administration Ansible

L'authentification privilégiée d'Ansible doit fonctionner
dans une fenêtre temporaire d'administration.

### Phase 1 — Préparation

- Authentification initiale avec BECOME password.
- Activation du service labspace-ansible-auth.
- Génération et validation du fichier sudoers temporaire.
- Programmation de l'expiration automatique.

### Phase 2 — Déploiement

- Authentification SSH avec la YubiKey.
- Authentification sudo par PAM-RSSH.
- Exécution des playbooks sans BECOME password.
- Réutilisation temporaire du cache d'authentification.

### Phase 3 — Fermeture

- Arrêt du service labspace-ansible-auth.
- Suppression du fichier sudoers temporaire.
- Invalidation du cache sudo.
- Retour à la politique d'authentification normale.

La fermeture doit également être garantie en cas
d'échec du déploiement, de déconnexion ou de redémarrage.