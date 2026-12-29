# PostgreSQL 18 sur Docker

Le [playbook dédié](../../playbooks/postgresql.yml) cible le groupe `vps`. Le rôle reste désactivé tant que `postgresql_manage` vaut `false`. L’autorisation de créer un cluster neuf est indépendante et temporaire.

- [Installer PostgreSQL ou gérer un cluster existant](../../docs/howto/postgresql.md)
- [Sauvegarder et tester une restauration](../../docs/howto/postgresql-sauvegardes.md)
- [Variables par défaut](defaults/main.yml) et [ordre des tâches](tasks/main.yml)

## Où intervenir ?

| Besoin | Fichiers |
| --- | --- |
| Changer l’image privée de GHCR | [Référence par digest](defaults/main.yml) et [téléchargement](tasks/image.yml) |
| Comprendre un refus de démarrage | [Stockage](tasks/storage.yml), [initialisation](tasks/bootstrap.yml) et [point d’entrée](templates/entrypoint.sh.j2) |
| Examiner les accès SQL | [Réseau interne](tasks/network.yml), [règles d’accès](templates/pg_hba.conf.j2) et [contrôles](tasks/validation.yml) |
| Modifier la planification ou la rétention | [Tâches de sauvegarde](tasks/backup.yml) et [service systemd](templates/labspace-postgresql-backup.service.j2) |

Le rôle gère le cluster et ses sauvegardes locales. Il ne crée pas les comptes applicatifs et ne réalise ni migration de version majeure ni restauration de production.
