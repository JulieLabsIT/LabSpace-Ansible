# Administrer les serveurs LabSpace avec Ansible

Exécute les commandes depuis la **racine du dépôt** pour utiliser [ansible.cfg](../../ansible.cfg). Ton poste de contrôle lit les fichiers du projet et se connecte aux serveurs en SSH. [Sélectionne ton inventaire](inventaire.md#gestion-des-inventaires-privés-avec-git-worktrees) avant de suivre les guides et garde la même source pour les commandes et les modifications de variables.

1. [Préparer et configurer un premier VPS](premiere-execution.md) pour passer des vérifications locales au déploiement.
2. [Gérer les inventaires et les secrets](inventaire.md) pour déclarer les cibles et adapter les comptes, les clés et les variables.
3. [Lire et modifier un rôle](roles.md) pour comprendre les tâches, les conditions, les tags et les résultats.
4. [Configurer les mises à jour et Ubuntu Pro](updates.md) pour comprendre le rôle `updates` et le tester sur un VPS.
5. [Configurer WireGuard, UFW et la route de retour](wireguard.md) pour relier le VPS au réseau local.
6. [Installer et vérifier Docker](docker.md) pour préparer les interfaces, le filtrage et les contrôles du moteur.
7. [Déployer Traefik et configurer HTTPS](traefik.md) avec Docker, Cloudflare, ACME et les contrôles AOP.
8. [Déployer la page de maintenance](maintenance.md) et vérifier le comportement du routeur de secours.
9. [Déployer PostgreSQL 18](postgresql.md) sur un stockage neuf ou gérer un cluster existant.
10. [Contrôler les sauvegardes PostgreSQL](postgresql-sauvegardes.md) et tester une restauration isolée.

## Réseau local

- [Utiliser une session sudo temporaire sur Aetherion v2](session-sudo-ansible.md) pour préparer et vérifier l'élévation Ansible avec PAM-RSSH.
- [Configurer le DNS de Nexus](nexus-dns.md) pour déployer dnsmasq et tester le résolveur NetworkManager.
- [Configurer la journalisation persistante sur Nexus](nexus-journald.md) pour appliquer les limites de rétention et vérifier le journal après redémarrage.

## Quel fichier modifier ?

| Besoin | Point de départ |
| --- | --- |
| Changer l’adresse, le port ou le compte de connexion | [Modèle d’inventaire](../../inventories/production/hosts.example.yml) |
| Personnaliser une machine | `host_vars/<alias>.yml` à côté de l’inventaire sélectionné |
| Changer l’ordre des rôles | [configure.yml](../../playbooks/configure.yml) |
| Voir les options disponibles | [Système](../../roles/common/defaults/main.yml), [comptes](../../roles/users/defaults/main.yml), [SSH](../../roles/ssh/defaults/main.yml), [UFW](../../roles/firewall/defaults/main.yml), [noyau](../../roles/hardening/defaults/main.yml), [mises à jour](../../roles/updates/defaults/main.yml), [WireGuard](../../roles/wireguard/defaults/main.yml), [Docker](../../roles/docker/defaults/main.yml), [Traefik](../../roles/traefik/defaults/main.yml), [PostgreSQL](../../roles/postgresql/defaults/main.yml) |
| Comprendre les contrôles de connexion | [preflight.yml](../../playbooks/preflight.yml) |

L’inventaire réel et ses variables sont ignorés par Git. Après un nouveau clonage, suis le guide d’inventaire avant la première exécution.
