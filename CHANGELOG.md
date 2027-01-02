# Changelog — LabSpace Ansible

[Accueil du projet](README.md) · [Roadmap](ROADMAP.md)

Ce document consigne les évolutions significatives et les validations de LabSpace-Ansible.

L'historique initial est consolidé à partir des travaux et résultats de tests réalisés depuis le 27 décembre 2026. Il ne prétend pas reconstituer chaque commit Git.

Les mentions « V1 » correspondent à la validation fonctionnelle des rôles et des services dans leur périmètre d'utilisation, et non à des tags de version créés dans Git.

## [Non publié]

### Ajouté

- Rôle LAN `sudo` pour installer PAM-RSSH V4 à partir d'un artefact vérifié et activer son intégration à sudo sur demande.
- Playbook `pre-ansible-sudo.yml` pour préparer et ouvrir une session sudo temporaire sur Ubuntu 26.04, avec expiration programmée par systemd.
- Prévalidation de la session et du cache sudo avant la collecte des faits dans le bloc LAN de `configure.yml` lorsque l'hôte utilise `/usr/bin/sudo.ws`.

### Modifié

- Ajout de `firewall`, `hardening`, `updates` et `docker` au bloc LAN selon les réglages de l'hôte. Dans ce bloc, `updates` est réservé aux cibles Ubuntu et requiert `updates_manage: true`.

### Corrigé

- Construction des règles de filtrage Docker IPv4 lorsque la liste d'exceptions est vide.

### Documentation

- Décrire la session sudo temporaire et suivre les validations restantes d'Aetherion v2 dans la roadmap.
- Documenter la sélection d’un inventaire privé avec Git worktrees et utiliser la même source dans les guides de déploiement.
- Préciser l’état de validation du verrou partagé dans le guide de restauration PostgreSQL.

Les travaux prévus figurent dans la [roadmap](ROADMAP.md).

## 1er janvier 2027 — Nexus v2 et infrastructure LAN V1

### Ajouté

- Intégration de Nexus v2, basé sur un Raspberry Pi 5 équipé de Raspberry Pi OS Lite 64 bits, Debian 13.
- Groupe `lan` dans l'organisation des inventaires.
- Bloc de configuration dédié aux équipements LAN dans `configure.yml`.
- Gestion des comptes utilisateurs et de leurs clés publiques sur les serveurs LAN.
- Intégration du durcissement OpenSSH dans le bloc LAN.
- Rôle `dns` pour le déploiement et la configuration de dnsmasq.
- Gestion de la résolution des noms du domaine interne vers l'adresse IPv4 configurée.
- Transmission des requêtes externes vers des serveurs DNS amont déclarés dans l'inventaire.
- Gestion facultative du résolveur système via NetworkManager.
- Déploiement d'une configuration DNS dédiée dans `/etc/dnsmasq.d/99-labspace.conf`.
- Validation du fragment de configuration dnsmasq avant son installation.
- Activation du service DNS au démarrage et redémarrage conditionnel lors d'une modification.
- Rôle facultatif `logging` pour la journalisation persistante avec systemd-journald.
- Déploiement du fragment `90-labspace-journald.conf`.
- Configuration des limites d'espace disque, de taille des fichiers, de rotation et de rétention des journaux.
- Validation des paramètres de journalisation avant leur déploiement.
- Redémarrage conditionnel de journald et transfert des entrées en attente vers le stockage persistant.
- Contrôle de l'état du service journald après application de la configuration.

### Modifié

- Remplacement de l'ancien équipement Nexus par un Raspberry Pi 5.
- Utilisation d'une adresse IPv4 statique sur l'interface Ethernet.
- Désactivation de l'interface Wi-Fi.
- Adaptation des règles UFW de transit à l'interface Ethernet.
- Remplacement du paquet `dnsutils` par `bind9-dnsutils` dans les prérequis communs.
- Séparation des configurations VPS et LAN dans `configure.yml`.
- Organisation des travaux Git avec des branches et worktrees distincts.
- Exclusion des entrées nommées `private` du suivi Git, y compris les liens symboliques correspondants.
- Élargissement progressif du périmètre de LabSpace-Ansible aux équipements Debian ARM64.

### Corrigé

- Comportement observé lors de l'installation des paquets essentiels sur Debian : Ansible signalait un changement malgré l'absence de nouveaux paquets installés.
- Configuration du résolveur de Nexus pour utiliser son propre service DNS au lieu des serveurs DNS annoncés par la box.
- Adaptation des règles réseau précédemment associées à l'interface Wi-Fi.

### Sécurité et maintenance

- Restriction des accès SSH et DNS de Nexus au réseau local conformément à la politique UFW définie.
- Maintien des clés privées WireGuard dans Ansible Vault.
- Séparation des autorisations de trafic local et du trafic routé entre WireGuard et le LAN.
- Désactivation du service DHCP de dnsmasq sur l'interface LAN.
- Protection contre les boucles de résolution DNS par l'utilisation de serveurs amont explicitement configurés et de la directive `no-resolv`.
- Configuration de journald adaptée aux contraintes de stockage du Raspberry Pi.
- Maintien des inventaires réels et des secrets hors du dépôt Git.

### Validation

- Connexion Ansible et élévation des privilèges sur Nexus v2.
- Installation et contrôle des prérequis communs.
- Résolution des noms internes depuis le réseau local.
- Résolution des domaines externes.
- Configuration du résolveur système via NetworkManager.
- Handshakes WireGuard opérationnels entre Nexus et Aegis.
- Communication bidirectionnelle dans le tunnel sans perte lors des tests.
- Vérification du transfert IPv4.
- Vérification des règles UFW associées aux services locaux et aux flux routés.
- Vérification de la configuration effective de journald, avec stockage persistant actif.
- Vérification de l'espace occupé par les journaux.
- Idempotence des rôles et playbooks testés.

Résultats significatifs :

| Périmètre | Résultat |
| --- | --- |
| Prévalidation | `ok=4 changed=0 unreachable=0 failed=0 skipped=0` |
| Préconfiguration commune | `ok=3 changed=0 unreachable=0 failed=0 skipped=11` |
| DNS | `ok=6 changed=0 unreachable=0 failed=0 skipped=0` |
| WireGuard et pare-feu | `ok=22 changed=0 unreachable=0 failed=0 skipped=3` |
| Journalisation | `ok=7 changed=0 unreachable=0 failed=0 skipped=0` |

Le projet dispose désormais d'un socle système et réseau élargi comprenant dix rôles fonctionnellement validés sur les douze rôles prévus.

### Documentation

- Ajout du [guide de configuration DNS de Nexus](docs/howto/nexus-dns.md).
- Ajout du [guide de journalisation persistante](docs/howto/nexus-journald.md).
- Actualisation des guides WireGuard, Docker et de première exécution pour tenir compte des groupes VPS et LAN.
- Actualisation du README avec l'architecture Nexus v2 et les nouveaux rôles.
- Actualisation de la roadmap avec les phases dédiées à Nexus v2 et Aetherion v2.
- Distinction entre validation fonctionnelle, idempotence et reconstruction intégrale.
- Correction du suivi de l'implémentation du verrou partagé PostgreSQL.

### Organisation du projet

- Fusion du chantier `feature/nexus` dans `main`.
- Clôture fonctionnelle du chantier Nexus v2.
- Réorientation des priorités vers la préparation d'Aetherion v2.
- Report des améliorations d'infrastructure non indispensables à la reprise du développement d'ElpisDD.

### Points ouverts

- Validation globale de Nexus après redémarrage.
- Vérification de la conservation des journaux des démarrages précédents.
- Documentation de la préparation initiale du Raspberry Pi.
- Documentation de la gestion des inventaires privés avec Git worktrees.
- Adaptation éventuelle des rôles de maintenance et de durcissement aux particularités de Debian.

Ces points ne bloquent pas la clôture fonctionnelle du chantier Nexus v2.

## 29 décembre 2026 — PostgreSQL 18 et sauvegardes V1

### Ajouté

- Rôle `postgresql` et playbook de déploiement séparé.
- Image PostgreSQL 18.7 personnalisée, publiée sur GHCR et épinglée par digest ; téléchargement conditionnel avec identifiants temporaires.
- Réseau interne `labspace-db`, configuration HBA et SCRAM, stockage persistant et service systemd.
- Script `labspace-postgresql-backup` : export des objets globaux et des bases en format custom, métadonnées, manifeste SHA-256, verrouillage des opérations de sauvegarde et publication atomique.
- Script `labspace-postgresql-restore-test` : restauration des rôles et des bases dans un conteneur temporaire sans réseau ni montage des données de production, puis nettoyage du volume anonyme.
- Verrou partagé dans le script de restauration afin de protéger les archives contre leur suppression pendant les opérations de restauration.
- Service et timer `labspace-postgresql-backup` (03:15 Europe/Paris, rattrapage des exécutions manquées), service durci et vérifié.
- Intégration Healthchecks.io via les hooks systemd, secret protégé dans Vault, transmission du démarrage et du résultat sans exposer les données de sauvegarde.
- Script de rétention : 14 jours, minimum trois sauvegardes, simulation par défaut.

### Validation

- Vérification des paramètres actifs PostgreSQL, de la version majeure, du répertoire des données, du HBA et du rejet du compte postgres via TCP.
- Redémarrage complet du VPS : démarrage automatique du service et identifiant de cluster inchangé.
- Idempotence du déploiement PostgreSQL avant les extensions de sauvegarde : `ok=31 changed=0 unreachable=0 failed=0 skipped=23`.
- Sauvegarde des archives avec répertoires 0700, fichiers 0600 et contrôles SHA-256 réussis.
- Restauration réelle de la base témoin `labspace_backup_probe` ; valeur `1|LabSpace-restore-ok` retrouvée.
- Service de sauvegarde exécuté via systemd et terminé avec `Result=success` et `ExecMainStatus=0`.
- Timer vérifié pour le 30 décembre à 03:15 CET.
- Signaux Healthchecks start/success reçus et sonde au vert.
- Simulation de la rétention réussie : trois sauvegardes protégées par le minimum et une quatrième conservée par ancienneté, aucune archive expirée.
- Dernier déploiement du rôle : `ok=41 changed=3 unreachable=0 failed=0 skipped=23` (déploiement de la rétention, pas un test final d'idempotence).

### Points ouverts

- Validation fonctionnelle du verrou partagé pour les restaurations.
- Test de suppression d'archives expirées hors production et activation de la rétention.
- Première exécution nocturne du timer.
- Test de réception d'une alerte d'échec.
- Rejeu idempotent après les dernières extensions.
- Sauvegarde chiffrée externalisée et essais de récupération.
- Migration des données ElpisDD.

Les sauvegardes locales ne constituent pas encore un plan de reprise complet.

## 29 décembre 2026 — Reverse proxy et exposition publique V1

### Ajouté

- Rôle `traefik` et playbook dédié ; réseau proxy externe avec IP fixe pour Traefik et réseau isolé pour l'API Docker via socket-proxy.
- Configuration Compose, statique et dynamique gérées par Ansible sous `/etc/labspace/compose/01-traefik/` ; service systemd `labspace-proxy.service`.
- Gestion des certificats Let's Encrypt via ACME DNS-01 Cloudflare avec stockage staging/production séparé.
- Certificats wildcard et domaines racine pour `labspace-julie.dev` et `gardiens-elpis.fr`.
- Page de maintenance Elpis servie par un conteneur Nginx non privilégié.

### Sécurité

- Exposition HTTPS de Traefik limitée aux plages IPv4 Cloudflare autorisées via `LABSPACE-DOCKER`, avec vérification de la destination et du port d'origine.
- TLS 1.3, SNI strict, échange hybride X25519MLKEM768 observé.
- Authenticated Origin Pulls personnalisés et autorités distinctes pour les deux zones ; validation du certificat client par Traefik.
- Redirection HTTP vers HTTPS gérée chez Cloudflare, suppression de la publication du port 80 à l'origine.
- Conservation de l'adresse cliente par les en-têtes des proxys de confiance dans les logs d'accès.

### Validation

- Certificats wildcard obtenus en staging puis en production et vérification des noms d'hôtes.
- TLS 1.2 et SNI inconnu rejetés ; connexions sans certificat client ou avec un certificat client non approuvé rejetées.
- Sondes HTTPS publiques des deux zones répondant via Cloudflare, avec certificats clients AOP distincts dans les journaux.
- Connexions directes au serveur depuis le poste de test sur 80/443 bloquées.
- Page de maintenance accessible ; services Traefik, socket-proxy et maintenance présents après redémarrage.
- Rôle Traefik idempotent : `ok=35 changed=0 unreachable=0 failed=0 skipped=1`.

### Points ouverts

- Vérification du renouvellement automatique des certificats en conditions réelles.
- Supervision Upptime.
- Surveillance de la stabilité IPv6 publique.
- Migration d'ElpisDD derrière Traefik, sans exposition directe de la base ou des services internes.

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

---

## Gestion des prochaines entrées

Ajouter les nouvelles évolutions dans la section `[Non publié]` en distinguant, lorsque pertinent :

- **Ajouté** : nouvelles fonctionnalités.
- **Modifié** : évolutions de configuration ou de comportement.
- **Corrigé** : corrections d'anomalies.
- **Sécurité** : modifications de protection et de maintenance.
- **Supprimé** : éléments retirés.
- **Validation** : résultats de tests significatifs.
- **Documentation** : nouveaux guides et évolutions documentaires.
- **Organisation du projet** : changements significatifs dans les méthodes de travail.

Lorsqu'un jalon ou une version est réellement validé, déplacer les entrées concernées sous sa date ou son numéro de version.

Les validations doivent refléter les tests réellement effectués. La présence d'une fonctionnalité dans le code ne constitue pas à elle seule une validation sur l'infrastructure cible.

Réserver les tâches futures à la [roadmap](ROADMAP.md).

## Convention des commits

Le projet privilégie une convention de messages inspirée des Conventional Commits :

```text
<type>(<périmètre>): <description>
```

Principaux types utilisés :

| Type | Utilisation |
| --- | --- |
| `feat` | Nouvelle fonctionnalité ou nouveau rôle. |
| `fix` | Correction d'un comportement incorrect. |
| `docs` | Documentation. |
| `refactor` | Réorganisation du code sans changement fonctionnel attendu. |
| `test` | Ajout ou modification de tests. |
| `chore` | Maintenance du dépôt et de son environnement. |
| `build` | Dépendances et processus de construction. |
| `ci` | Intégration continue. |

Exemples :

```text
feat(nexus): configurer la journalisation persistante
fix(common): garantir l'idempotence des paquets essentiels
docs(roadmap): actualiser les priorités de LabSpace
chore(git): ignorer le répertoire private
```

Les messages doivent décrire clairement le changement effectué.

Un corps de commit peut compléter le titre afin de préciser le contexte, les motivations, les limites et les validations réalisées.