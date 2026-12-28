# Docker sur les VPS Ubuntu

Le rôle installe Docker Engine, son client, containerd, Buildx et Compose. Il configure le démon, prépare le filtrage IPv4 et IPv6 avant le démarrage du service, puis vérifie l’état réel du système.

Dans [configure.yml](../../playbooks/configure.yml), le rôle porte le tag `docker`. Il reste inactif par défaut. Pour l’activer sur un hôte, définis `docker_manage: true` et renseigne `docker_firewall_ingress_interfaces` avec au moins une interface.

Consulte le [guide de déploiement](../../docs/howto/docker.md) avant la première exécution. Les [valeurs par défaut](defaults/main.yml) définissent les paquets, les réseaux et la configuration complète du démon. L’[ordre des tâches](tasks/main.yml) détermine quand le service démarre et quand les contrôles sont chargés.
