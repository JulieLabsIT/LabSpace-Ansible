# Traefik

Le [playbook dédié](../../playbooks/traefik.yml) gère Traefik et son proxy d’accès à l’API Docker avec Compose et systemd. Il cible les membres de `vps` pour lesquels `traefik_manage` vaut `true`.

Docker et Compose doivent déjà fonctionner sur la cible. Le poste de contrôle utilise la collection `community.docker`. Par défaut, seul le port HTTPS 443 est publié sur la boucle locale et ACME est désactivé.

- [Guide de déploiement, certificats et diagnostic](../../docs/howto/traefik.md)
- [Options disponibles](defaults/main.yml)
- [Ordre des tâches](tasks/main.yml)
- [Exceptions IPv4 du pare-feu Docker](../../docs/howto/docker.md#autoriser-un-flux-ipv4-vers-traefik)

Le rôle prend en charge plusieurs sondes ACME et des politiques TLS par autorité. Voir aussi la [page de maintenance](../../docs/howto/maintenance.md) qui utilise une de ces politiques.
