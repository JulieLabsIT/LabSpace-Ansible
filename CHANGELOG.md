# Changelog — LabSpace Ansible

[Accueil du projet](README.md) · [Roadmap](ROADMAP.md)

Ce document consigne les évolutions significatives et les validations de LabSpace-Ansible.

L'historique initial est consolidé à partir des travaux et résultats de tests des 27 et 28 décembre 2026. Il ne prétend pas reconstituer chaque commit Git. Les mentions « V1 » correspondent à la validation des rôles et non à des tags de version créés dans Git.

## [Non publié]

### Documentation

- Enrichissement du README principal.
- Ajout des documents ROADMAP.md et CHANGELOG.md pour structurer le suivi du projet.

Les travaux prévus figurent dans la [roadmap](ROADMAP.md).

## 28 décembre 2026 — Docker V1

### Ajouté

- Rôle `docker` avec configuration du dépôt officiel, installation, configuration du daemon, filtrage, activation systemd et validation.
- Dépôt APT Docker au format Deb822 et clé GPG dédiée.
- Installation des paquets Docker Engine, CLI, containerd, Buildx et Compose, sans démarrage automatique pendant l'installation.
- Template `daemon.json` généré à partir des variables Ansible et validé par `dockerd --validate`.
- Paramétrage du bridge Docker et des pools de sous-réseaux, distincts des plages du LAN et de WireGuard.
- Script `labspace-docker-firewall` et surcharge systemd pour installer les règles avant le démarrage de Docker.
- Règles de filtrage dédiées IPv4 et IPv6 dans la chaîne `LABSPACE-DOCKER`, appelée via `DOCKER-USER`.
- Contrôles automatisés de l'état des services, de la sécurité du daemon, de la configuration du bridge et de l'ordre des chaînes de filtrage.

### Sécurité et maintenance

- Pilote de logs `local`, rotation de 20 Mo sur cinq fichiers par conteneur.
- Activation de Live Restore et de `no-new-privileges` par défaut.
- Conservation d'AppArmor et de Seccomp.
- Publication implicite des ports limitée à localhost sur les réseaux bridge concernés.
- Blocage des flux entrants depuis les interfaces déclarées vers les bridges Docker standards, avec maintien du retour des connexions établies.
- Redémarrage conditionnel du daemon uniquement lorsque les fichiers de configuration ou de filtrage changent.

### Corrigé

- Gestion du mode check lors de la simulation d'une installation sur une machine ne possédant pas encore les dépendances.
- Suppression du bruit généré par les vérifications d'existence des règles iptables.
- Correction des assertions sur les options de sécurité Docker : prise en charge des informations de profil ajoutées aux noms des options.
- Correction de l'indentation des directives `register` dans les tâches de déploiement.

### Validation

- Versions installées lors du jalon : Docker Engine **29.10.2**, containerd **2.4.3**, Buildx **0.39.1** et Docker Compose **5.8.1**.
- Exécution réussie du conteneur `hello-world`.
- Tests HTTP locaux positifs et blocage des connexions IPv4 depuis Internet et WireGuard.
- Test de publication IPv6 sur un réseau Docker dual-stack : le compteur de la règle de blocage a confirmé le filtrage.
- Redémarrage conditionnel éprouvé en modifiant la configuration de rotation des logs, puis en rétablissant la valeur initiale.
- Conservation des règles après rechargement d'UFW sans redémarrage de Docker.
- Redémarrage complet d'Aegis effectué via Ansible en 42 secondes.
- Démarrage automatique de Docker, containerd et WireGuard ; persistance des chaînes IPv4/IPv6.
- Communication avec Nexus opérationnelle après redémarrage, sans perte sur les quatre paquets du test.

Dernier résultat du playbook Docker après redémarrage :

```text
vps01 : ok=36 changed=0 unreachable=0 failed=0 skipped=1
```

### Points ouverts

- Instabilité intermittente de la connectivité IPv6 publique : la cause précise n'a pas été établie.
- Le filtrage a été validé pour les bridges Docker standards et les interfaces déclarées. Les modes réseau différents et les futures exceptions de publication doivent être contrôlés séparément.
- La reconstruction intégrale d'un VPS vierge reste à éprouver.

## 27–28 décembre 2026 — Réseau privé WireGuard V1

### Ajouté

- Rôle `wireguard` et playbook dédié au réseau privé.
- Intégration de Nexus dans l'inventaire Ansible et validation de l'élévation des privilèges.
- Déploiement des configurations WireGuard à partir de variables privées et de clés protégées dans Ansible Vault.
- Contrôles de présence des clés, de leur cohérence et de l'activation du service.
- Gestion du forwarding IPv4 sur Nexus pour les flux routés nécessaires.
- Prise en charge des règles UFW routées et des adresses de destination dans le rôle `firewall`.

### Modifié

- Remplacement du sous-réseau de tunnel initial `10.77.0.0/24` par un sous-réseau dédié en `192.168.77.0/24`, afin d'éviter les conflits constatés avec le réseau privé de l'opérateur.
- Nettoyage des règles UFW redondantes de Nexus et restriction de l'accès SSH/DNS au LAN selon la configuration retenue.

### Validation

- Handshakes WireGuard opérationnels entre Aegis et Nexus.
- Ping bidirectionnel sans perte lors des tests.
- Contrôle de l'idempotence du playbook WireGuard.
- Routage temporaire vers les services d'Aetherion testé ; les règles temporaires de publication ne font pas partie du socle de production définitif.
- Tunnel opérationnel côté Aegis après redémarrage du VPS.

## 27 décembre 2026 — Mises à jour et Ubuntu Pro V1

### Ajouté

- Rôle `updates` pour la maintenance APT et les mises à jour automatiques.
- Configuration `90-labspace-updates.conf` gérée par Ansible.
- Activation des timers APT et automatisation de la maintenance des paquets.
- Contrôles d'état Ubuntu Pro via les API du client.
- Rattachement de la machine en utilisant un jeton stocké dans le Vault et activation des services ESM Infra, ESM Apps et Livepatch.

### Sécurité et maintenance

- Nettoyage des anciens noyaux et des dépendances nouvellement inutilisées.
- Désactivation du redémarrage automatique dans la politique unattended-upgrades.
- Activation conditionnelle des services Ubuntu Pro manquants.

### Validation

- Rattachement Ubuntu Pro réussi sur Aegis.
- Livepatch indique un noyau pris en charge et aucun correctif à appliquer au moment du test.
- Simulation et réexécution idempotente du rôle : `changed=0`, `failed=0`.

## 27 décembre 2026 — Fondation et durcissement V1

### Ajouté

- Arborescence initiale LabSpace-Ansible : inventaires, rôles, playbooks et documentation.
- Configuration du contrôleur Ansible sur Aetherion avec authentification SSH par clé et élévation de privilèges.
- Rôles `common`, `users`, `ssh`, `firewall` et `hardening`.
- Inventaires privés et fichiers sensibles exclus du suivi Git.
- Politique UFW IPv4/IPv6, durcissement OpenSSH et configuration des utilisateurs.
- AppArmor et paramètres sysctl gérés dans `90-labspace-hardening.conf`.
- Gestion du mode simulation et application sélective des paramètres sysctl non conformes.

### Validation

- Connexion Ansible et accès administrateur confirmés.
- Cinq premiers rôles éprouvés individuellement sur Aegis.
- Idempotence du rôle hardening confirmée : `ok=7 changed=0 unreachable=0 failed=0`.
- Audit global de persistance du durcissement à compléter.

## Gestion des prochaines entrées

Ajouter les nouvelles évolutions dans la section `[Non publié]` en distinguant, lorsque pertinent :

- **Ajouté** : nouvelles fonctionnalités.
- **Modifié** : évolutions de configuration ou de comportement.
- **Corrigé** : corrections d'anomalies.
- **Sécurité** : modifications de protection et de maintenance.
- **Supprimé** : éléments retirés.
- **Validation** : résultats de tests significatifs.

Lorsqu'un jalon ou une version est réellement validé, déplacer les entrées concernées sous sa date ou son numéro de version. Réserver les tâches futures à la roadmap.

