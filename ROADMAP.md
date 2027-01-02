# Roadmap — LabSpace Ansible

[Accueil du projet](README.md) · [Changelog](CHANGELOG.md)

**Dernière actualisation : 1er janvier 2027**

## Objectif

Pouvoir reconstruire, à partir d'une installation Linux vierge, le socle système, réseau et applicatif d'une machine LabSpace de manière sécurisée, reproductible et idempotente, avec le minimum d'interventions manuelles.

L'infrastructure repose sur plusieurs catégories d'équipements :

- Serveurs publics.
- Serveurs internes et environnements de développement.
- Équipements réseau et passerelles.
- Machines virtuelles et serveurs physiques.
- Architectures x86-64 et ARM64.

Chaque machine doit recevoir une configuration adaptée à sa fonction, à son système d'exploitation et à son exposition réseau.

L'objectif n'est pas d'appliquer systématiquement tous les rôles à chaque équipement, mais de disposer d'un environnement cohérent, maintenable et suffisamment sécurisé pour son usage.

## Priorités opérationnelles

Les phases techniques décrites dans ce document ne représentent pas nécessairement leur ordre d'exécution.

Les priorités actuelles sont les suivantes :

| Ordre | Chantier | État |
| --- | --- | --- |
| 1 | Nexus v2 — DNS et passerelle réseau | ✅ Fonctionnel |
| 2 | Préparation d'Aetherion v2 | 🔄 En cours |
| 3 | Migration d'Aetherion v1 vers Aetherion v2 | ⏳ À réaliser |
| 4 | Finalisation de l'infrastructure Aegis | ⏸️ En attente |
| 5 | Reprise du développement d'ElpisDD | ⏸️ En attente |
| 6 | Déploiement public d'ElpisDD | ⏳ À réaliser |
| 7 | Automatisation avancée, supervision et reconstruction | ⏳ Travaux progressifs |

La mise en place d'un environnement de développement stable constitue désormais la priorité immédiate.

Les améliorations non indispensables à son fonctionnement ne doivent pas retarder indéfiniment la reprise du développement applicatif.

## Avancement du socle Ansible

**Socle élargi : 10 rôles sur 12 fonctionnellement validés en V1.**

| Rôle | État | Périmètre de validation |
| --- | --- | --- |
| `common` | ✅ Validé | Prérequis communs sur Aegis et Nexus. |
| `users` | ✅ Validé | Comptes, groupes et privilèges. |
| `ssh` | ✅ Validé | Accès par clé et sécurisation du service. |
| `firewall` | ✅ Validé | UFW et règles de filtrage déclaratives. |
| `hardening` | ✅ Validé | AppArmor et sysctl sur Aegis. |
| `updates` | ✅ Validé | Maintenance APT, Ubuntu Pro, ESM et Livepatch sur Aegis. |
| `logging` | ✅ Validé | Journal système persistant sur Nexus. |
| `dns` | ✅ Validé | dnsmasq et résolveur NetworkManager sur Nexus. |
| `wireguard` | ✅ Validé | Tunnel Aegis–Nexus et routage associé. |
| `docker` | ✅ Validé | Docker, filtrage, idempotence et persistance après reboot sur Aegis. |
| `bootstrap` | ⏳ À finaliser | Initialisation automatisée d'une installation vierge. |
| `audit` | ⏳ À développer | Contrôle indépendant de l'état et de la conformité. |

### Services applicatifs

| Rôle | État | Périmètre de validation |
| --- | --- | --- |
| `traefik` | ✅ Validé V1 | Reverse proxy, ACME, Cloudflare et AOP personnalisé sur Aegis. |
| `postgresql` | ✅ Validé V1 | Service, sauvegardes et restauration isolée ; rétention en simulation. |

Les validations portent sur les systèmes et usages effectivement testés.

La compatibilité avec toutes les distributions Linux, l'audit global et la reconstruction intégrale ne sont pas encore considérés comme validés.

---

## Phase 1 — Fondation Ansible

**État : terminée**

- [x] Installer Ansible sur Aetherion.
- [x] Créer le dépôt LabSpace-Ansible et son arborescence.
- [x] Mettre en place les inventaires et la séparation des variables privées.
- [x] Configurer Ansible Vault.
- [x] Configurer l'authentification SSH par clé.
- [x] Valider la connectivité et l'élévation des privilèges.
- [x] Versionner le projet sur GitHub.
- [x] Séparer les groupes d'inventaire `vps`, `lan` et `wireguard`.
- [x] Mettre en place une organisation des travaux avec Git worktrees.
- [x] Exclure les données privées et les secrets du suivi Git.
- [ ] Documenter l'utilisation d'un inventaire privé partagé entre les worktrees.
- [ ] Compléter le modèle d'inventaire avec les groupes LAN et WireGuard.
- [ ] Documenter la restauration de l'environnement du contrôleur Ansible.

**Critère de clôture :** disposer d'un environnement Ansible fonctionnel, versionné et capable d'administrer les machines de l'infrastructure sans stocker les secrets dans Git.

Les améliorations documentaires restantes ne bloquent pas les autres phases.

## Phase 2 — Configuration et sécurisation système

**État : validée sur Aegis existant**

- [x] Configurer les prérequis communs et les comptes administrateurs.
- [x] Sécuriser OpenSSH.
- [x] Configurer les règles et politiques UFW.
- [x] Activer AppArmor.
- [x] Déployer les paramètres sysctl de durcissement.
- [x] Configurer les mises à jour automatiques, les timers APT et la maintenance des paquets.
- [x] Automatiser le rattachement Ubuntu Pro et l'activation d'ESM/Livepatch lorsque prévus par l'inventaire.
- [x] Vérifier l'idempotence de chaque rôle sur Aegis.
- [x] Réaliser un premier audit manuel avec Lynis.
- [ ] Confirmer l'ensemble des paramètres de sécurité et de maintenance lors de l'audit global après redémarrage.
- [ ] Documenter une politique de mise à jour des paquets provenant de dépôts tiers, notamment Docker.
- [ ] Adapter progressivement les rôles aux différences entre Ubuntu et Debian.
- [ ] Finaliser la stratégie des accès SSH interactifs avec YubiKey et accès de secours.

**Critère de clôture définitive :** configuration reconduite sur une installation vierge, avec accès administrateur et contrôles de sécurité conformes au rôle de la machine.

## Phase 3 — Réseau privé WireGuard

**État : V1 validée**

- [x] Déployer WireGuard sur Aegis et Nexus.
- [x] Définir les adresses et pairs via l'inventaire.
- [x] Protéger les clés privées dans le Vault.
- [x] Vérifier la cohérence des paires de clés.
- [x] Mettre en service le tunnel et contrôler les handshakes.
- [x] Vérifier les communications bidirectionnelles.
- [x] Tester le routage nécessaire entre Aegis et le LAN LabSpace.
- [x] Écarter les conflits liés aux plages privées utilisées par le réseau de l'opérateur.
- [x] Vérifier l'idempotence et le démarrage automatique de WireGuard côté Aegis.
- [x] Déployer les règles de filtrage associées au trafic routé.
- [x] Automatiser la configuration de la route de retour sur Aetherion.
- [x] Réintégrer Nexus v2 dans le tunnel WireGuard.
- [x] Adapter les règles de transit à l'interface Ethernet de Nexus v2.
- [ ] Confirmer la persistance du routage voulu après redémarrage de l'ensemble des équipements concernés.
- [ ] Adapter la route de retour et les règles nécessaires lors de la migration vers Aetherion v2.
- [ ] Supprimer les exceptions temporaires liées à l'ancien chemin d'exposition d'ElpisDD dès qu'elles ne sont plus nécessaires.

**Critère de clôture définitive :** tunnel et flux strictement autorisés opérationnels après reconstruction des équipements concernés, sans ouverture injustifiée du LAN.

## Phase 4 — Socle Docker

**État : V1 validée le 28 décembre 2026 sur Aegis**

- [x] Déployer le dépôt officiel Docker et sa clé de signature dédiée.
- [x] Installer Docker Engine, containerd, Buildx et Compose sans démarrage automatique pendant l'installation.
- [x] Configurer le daemon et valider sa configuration avant déploiement.
- [x] Définir les plages d'adresses Docker et les valeurs de journalisation.
- [x] Activer Live Restore et les restrictions de privilèges par défaut.
- [x] Limiter la publication implicite des ports à localhost.
- [x] Déployer un filtrage personnalisé dans les chaînes Docker IPv4 et IPv6.
- [x] Garantir l'installation du filtrage avant le démarrage du daemon via systemd.
- [x] Tester la publication de ports et leur blocage effectif depuis l'extérieur.
- [x] Automatiser les contrôles de conformité dans `validation.yml`.
- [x] Redémarrer le daemon uniquement lorsque sa configuration ou son filtrage change.
- [x] Vérifier l'idempotence sur Aegis existant.
- [x] Vérifier la conservation du filtrage après rechargement d'UFW seul.
- [x] Vérifier le démarrage automatique et les règles après un redémarrage complet.
- [x] Documenter l'installation, le filtrage et les contrôles dans un guide pratique.
- [ ] Finaliser la documentation spécifique du rôle Docker.
- [ ] Définir la politique de mise à niveau et la stratégie de versions des paquets Docker.
- [ ] Valider le filtrage Docker avec une liste vide d'exceptions IPv4. La construction des règles traite déjà ce cas dans le rôle.
- [ ] Adapter et valider les politiques Docker pour les serveurs internes.
- [ ] Déployer et valider le rôle Docker sur Aetherion v2.

**Dernière validation constatée sur Aegis :**

```text
vps01 : ok=36 changed=0 unreachable=0 failed=0 skipped=1
```

**Critère de clôture :** disposer d'un moteur Docker reproductible, sécurisé et adapté à la fonction de chaque serveur.

## Phase 5 — Reverse proxy et services publics

**État : services principaux opérationnels sur Aegis ; finalisation suspendue jusqu'à la migration d'Aetherion**

### Traefik

- [x] Définir le modèle de déploiement et la topologie réseau des conteneurs.
- [x] Préparer le réseau Docker proxy et le socket-proxy isolé.
- [x] Définir les exceptions explicites pour HTTPS en IPv4, limitées aux plages Cloudflare, à l'IP de Traefik et au port d'origine.
- [x] Configurer le DNS Cloudflare et les certificats Let's Encrypt wildcard via DNS-01, en staging puis en production.
- [x] Limiter les privilèges du reverse proxy et son accès à l'API Docker.
- [x] Appliquer TLS 1.3, SNI strict, deux politiques AOP personnalisées et le rejet des certificats clients absents ou non approuvés.
- [x] Tester les sondes HTTPS des deux zones et la redirection HTTP vers HTTPS côté Cloudflare.
- [x] Fermer la publication HTTP à l'origine.
- [x] Vérifier l'idempotence du rôle Traefik.
- [x] Documenter le déploiement et les contrôles HTTPS.
- [ ] Vérifier le renouvellement des certificats en conditions réelles.
- [ ] Surveiller la stabilité de l'IPv6 publique.
- [ ] Déterminer si une entrée IPv6 directe à l'origine est nécessaire.

Le trajet client–Cloudflare peut déjà utiliser IPv6 ; le trajet Cloudflare–Aegis observé utilise IPv4.

### Page de maintenance

- [x] Déployer une page de maintenance publique.
- [x] Mettre en place un conteneur Nginx dédié.
- [x] Intégrer le routeur de maintenance à Traefik.
- [x] Appliquer la politique AOP correspondant au domaine.
- [x] Retourner un statut HTTP 503 avec les en-têtes adaptés.
- [x] Vérifier l'accessibilité publique.
- [x] Vérifier le redémarrage de Traefik, du socket-proxy et du conteneur de maintenance.
- [x] Documenter le déploiement et le fonctionnement du routeur de secours.
- [ ] Valider la coexistence avec le futur routeur applicatif ElpisDD.

### PostgreSQL 18 et sauvegardes

- [x] Déployer l'image PostgreSQL personnalisée GHCR par digest avec authentification temporaire et suppression des identifiants.
- [x] Créer le réseau interne `labspace-db` et conserver la base sans port publié.
- [x] Déployer les configurations, le stockage persistant, les secrets et le service systemd.
- [x] Vérifier la configuration active, les règles HBA, le rejet du compte postgres via TCP et la persistance de l'identifiant de cluster après reboot.
- [x] Déployer une sauvegarde logique par base et des objets globaux, avec contrôle d'intégrité et publication atomique.
- [x] Restaurer les archives dans une instance jetable et retrouver la donnée témoin.
- [x] Déployer et vérifier le service de sauvegarde et le timer quotidien à 03:15 Europe/Paris.
- [x] Superviser les sauvegardes via Healthchecks.io.
- [x] Vérifier les signaux de démarrage et de réussite.
- [x] Déployer et simuler la politique de rétention de 14 jours, minimum trois sauvegardes.
- [x] Implémenter le verrou partagé dans le script de restauration.
- [x] Documenter le déploiement, les sauvegardes et la restauration.
- [ ] Déployer et valider la version intégrant le verrou partagé si nécessaire.
- [ ] Tester l'exclusion mutuelle entre sauvegarde, restauration et rétention.
- [ ] Éprouver la suppression d'une archive expirée dans un environnement temporaire.
- [ ] Activer la rétention réelle après validation.
- [ ] Vérifier la livraison d'une alerte d'échec.
- [ ] Confirmer le déclenchement nocturne réel du timer.
- [ ] Rejouer le rôle complet pour confirmer l'idempotence après la dernière extension.
- [ ] Prévoir des restaurations périodiques et la surveillance de la capacité de stockage.

Les scripts de sauvegarde et de rétention utilisent un verrou exclusif.

Le script de restauration utilise un verrou partagé afin de protéger les archives nécessaires pendant une restauration.

L'implémentation est présente dans le dépôt, mais son fonctionnement doit encore être validé sur l'équipement cible.

**Critère de clôture :** sauvegarde et restauration éprouvées, rétention validée, alertes opérationnelles.

L'externalisation est suivie dans la phase de reprise d'activité.

## Phase 6 — Nexus v2

**État : V1 fonctionnelle — 1er janvier 2027**

### Migration matérielle

- [x] Remplacer l'ancien équipement Nexus par un Raspberry Pi 5.
- [x] Installer Raspberry Pi OS Lite 64 bits, basé sur Debian 13.
- [x] Configurer une adresse IPv4 statique sur Ethernet.
- [x] Désactiver l'interface Wi-Fi.
- [x] Configurer l'accès SSH par clé.
- [x] Intégrer l'équipement à l'inventaire Ansible.
- [x] Vérifier l'accès administrateur.

### Intégration Ansible

- [x] Créer un groupe d'inventaire dédié aux équipements LAN.
- [x] Ajouter un bloc de configuration LAN dans `configure.yml`.
- [x] Déployer les prérequis du rôle `common`.
- [x] Adapter les paquets essentiels aux besoins de Debian.
- [x] Intégrer la gestion des comptes.
- [x] Intégrer la sécurisation SSH.
- [x] Vérifier l'idempotence des rôles testés.

### DNS local

- [x] Créer le rôle `dns`.
- [x] Installer et configurer dnsmasq.
- [x] Déployer la configuration dans `/etc/dnsmasq.d/`.
- [x] Configurer la résolution du domaine interne.
- [x] Configurer les serveurs DNS amont.
- [x] Vérifier la résolution des services internes.
- [x] Vérifier la résolution des domaines externes.
- [x] Automatiser la configuration du résolveur système via NetworkManager.
- [x] Éviter la dépendance directe du résolveur de Nexus aux DNS annoncés par la box.
- [x] Vérifier l'idempotence.

### Journalisation

- [x] Créer le rôle `logging`.
- [x] Activer la journalisation persistante.
- [x] Configurer les limites de stockage.
- [x] Configurer les paramètres de rotation et de rétention.
- [x] Adapter les limites au stockage du Raspberry Pi.
- [x] Vérifier la configuration effective de journald.
- [x] Vérifier l'espace occupé par les journaux.
- [x] Vérifier l'idempotence du rôle.

### Réseau privé et pare-feu

- [x] Rétablir le tunnel WireGuard vers Aegis.
- [x] Vérifier les handshakes.
- [x] Vérifier les communications bidirectionnelles.
- [x] Activer le transfert IPv4.
- [x] Adapter les règles UFW à Ethernet.
- [x] Vérifier la présence des règles d'accès SSH et DNS.
- [x] Vérifier les règles de transit vers Aetherion.

### Documentation et validation

- [x] Documenter la configuration DNS.
- [x] Documenter la journalisation persistante.
- [x] Actualiser les guides liés au réseau privé.
- [x] Fusionner le chantier Nexus dans `main`.
- [ ] Documenter la préparation initiale du Raspberry Pi.
- [ ] Effectuer une validation globale après redémarrage de Nexus.
- [ ] Vérifier la persistance du journal du démarrage précédent.

### Améliorations non bloquantes

- [ ] Évaluer les besoins d'automatisation de la maintenance APT sur Debian.
- [ ] Définir une stratégie de sauvegarde et de reconstruction de Nexus.
- [ ] Ajouter des contrôles de disponibilité DNS et WireGuard.
- [ ] Étudier une future redondance du DNS local si les besoins le justifient.

Ces améliorations ne sont pas nécessaires pour clôturer le chantier fonctionnel actuel.

Nexus n'a pas vocation à recevoir systématiquement le même niveau de configuration qu'un serveur public.

**Critère de clôture fonctionnelle :** Nexus assure la résolution DNS locale et externe, maintient le tunnel WireGuard et permet l'administration de ses services avec Ansible.

Ce critère est atteint pour les besoins actuels de LabSpace.

## Phase 7 — Aetherion v2

**État : préparation en cours, migration à valider**

Aetherion v2 doit remplacer progressivement l'environnement de développement hébergé dans la machine virtuelle Aetherion v1.

L'objectif est de disposer d'un serveur physique dédié, indépendant de la disponibilité du poste de travail principal.

### 7.1 — Préparation du serveur

- [ ] Vérifier le matériel et les périphériques disponibles.
- [ ] Choisir le système d'exploitation définitif.
- [ ] Définir l'organisation du stockage.
- [ ] Définir la stratégie de partitionnement et de sauvegarde.
- [ ] Installer le système.
- [ ] Configurer le nom de machine.
- [ ] Configurer une adresse réseau stable.
- [ ] Configurer la résolution DNS via Nexus.
- [ ] Vérifier la connectivité réseau.
- [ ] Configurer l'accès SSH et les privilèges administrateur.

### 7.2 — Intégration à LabSpace Ansible

- [ ] Définir l'identifiant Ansible d'Aetherion v2.
- [ ] Intégrer le serveur à l'inventaire.
- [ ] Déterminer les groupes et variables associés.
- [ ] Valider la connexion avec `preflight.yml`.
- [ ] Adapter le périmètre des rôles au serveur de développement.
- [ ] Déployer les prérequis système.
- [ ] Configurer les utilisateurs et les accès SSH.
- [ ] Configurer le pare-feu.
- [ ] Configurer la journalisation persistante.
- [ ] Configurer la synchronisation horaire.
- [ ] Configurer les mises à jour automatiques.
- [ ] Adapter le durcissement système aux besoins du développement.
- [ ] Vérifier l'idempotence des rôles appliqués.

#### Session d'administration Ansible

Le chantier ajoute la préparation d'une session sudo temporaire pour les hôtes LAN sous Ubuntu 26.04 et sa prévalidation dans `configure.yml`. [Procédure et état des essais](docs/howto/session-sudo-ansible.md).

- [ ] Valider la chaîne complète sur Aetherion v2, de l'ouverture à la réutilisation du cache.
- [ ] Vérifier le retrait de la politique temporaire et l'invalidation du cache après expiration, échec de déploiement, déconnexion et redémarrage.
- [ ] Créer `pre-configure.yml` pour séparer la préparation initiale (`common`, `users`, `sudo` au minimum) de la configuration des services, en adaptant les périmètres LAN et VPS.
- [ ] Prévoir une fermeture explicite avec `post-ansible-sudo.yml`.
- [ ] Valider la chaîne sur un système vierge et documenter la reprise après échec.

### 7.3 — Environnement Docker

- [ ] Définir les plages de réseaux Docker.
- [ ] Adapter les règles de filtrage au LAN et aux flux autorisés depuis WireGuard.
- [ ] Déployer Docker et Compose.
- [ ] Vérifier les permissions et les accès administratifs.
- [ ] Configurer le reverse proxy interne.
- [ ] Préparer les réseaux nécessaires aux applications.
- [ ] Vérifier que les services internes ne sont pas exposés involontairement sur Internet.
- [ ] Tester le démarrage automatique des services.
- [ ] Vérifier la persistance après redémarrage.

### 7.4 — Migration des services et des données

- [ ] Inventorier les services actuellement hébergés sur Aetherion v1.
- [ ] Identifier les projets, volumes, données et configurations nécessaires.
- [ ] Sauvegarder les bases de données.
- [ ] Sauvegarder les configurations Docker et les secrets applicatifs.
- [ ] Préparer une procédure de retour arrière.
- [ ] Restaurer les données sur Aetherion v2.
- [ ] Migrer l'environnement de développement ElpisDD.
- [ ] Migrer les autres services internes conservés.
- [ ] Vérifier les accès via les noms DNS internes.
- [ ] Adapter les enregistrements DNS de Nexus lors de la bascule.
- [ ] Adapter les routes et les règles WireGuard nécessaires.
- [ ] Vérifier le fonctionnement des services depuis les postes du LAN.

### 7.5 — Migration du contrôleur Ansible

- [ ] Installer Ansible et ses dépendances.
- [ ] Récupérer le dépôt LabSpace-Ansible.
- [ ] Reconstituer l'organisation des branches et worktrees utiles.
- [ ] Migrer les inventaires privés.
- [ ] Configurer l'accès aux secrets Ansible Vault.
- [ ] Rétablir les moyens d'authentification SSH nécessaires.
- [ ] Vérifier l'administration de Nexus depuis le nouveau contrôleur.
- [ ] Vérifier l'administration d'Aegis depuis le nouveau contrôleur.
- [ ] Valider la configuration de l'agent SSH et des accès par YubiKey lorsque nécessaires.
- [ ] Documenter la procédure de récupération du contrôleur.

### 7.6 — Bascule définitive

- [ ] Valider le fonctionnement global d'Aetherion v2.
- [ ] Vérifier les sauvegardes et les données restaurées.
- [ ] Vérifier l'environnement de développement.
- [ ] Vérifier les dépendances DNS et réseau.
- [ ] Redémarrer Aetherion v2.
- [ ] Vérifier le démarrage automatique des services.
- [ ] Rejouer les rôles Ansible applicables.
- [ ] Confirmer l'absence de dépendance résiduelle à Aetherion v1.
- [ ] Conserver temporairement une possibilité de retour arrière.
- [ ] Arrêter Aetherion v1 après validation de la migration.
- [ ] Mettre à jour la documentation d'architecture.

**Critère de clôture :** Aetherion v2 héberge un environnement de développement fonctionnel et reproductible, administre les autres équipements LabSpace et ne dépend plus de l'ancienne machine virtuelle.

## Phase 8 — Reprise et déploiement d'ElpisDD

**État : en attente de la validation de l'environnement de développement**

### Reprise du développement

- [ ] Valider l'environnement de développement sur Aetherion v2.
- [ ] Vérifier les outils et dépendances nécessaires au projet.
- [ ] Vérifier les accès aux dépôts Git.
- [ ] Vérifier le fonctionnement de la base de développement.
- [ ] Vérifier les services et conteneurs nécessaires.
- [ ] Reprendre le développement fonctionnel de l'application.

Le développement doit rester indépendant des améliorations d'infrastructure non indispensables.

### Préparation du déploiement public

- [ ] Définir la version d'ElpisDD à déployer.
- [ ] Définir les images et services nécessaires à la production.
- [ ] Identifier les données et secrets à migrer.
- [ ] Produire et vérifier les sauvegardes nécessaires.
- [ ] Créer les rôles SQL et la base dédiés à ElpisDD.
- [ ] Attribuer le minimum de privilèges.
- [ ] Préparer les variables et secrets de production.
- [ ] Définir les réseaux Docker nécessaires.
- [ ] Préparer le routeur Traefik et la politique TLS associée.
- [ ] Déployer les services nécessaires sur Aegis.
- [ ] Restaurer les données et tester l'application avant la bascule publique.
- [ ] Prévoir un retour arrière en cas d'échec.

### Mise en production

- [ ] Valider le fonctionnement applicatif.
- [ ] Valider les connexions HTTPS publiques.
- [ ] Vérifier les politiques Cloudflare et AOP.
- [ ] Vérifier l'absence d'exposition directe de PostgreSQL.
- [ ] Vérifier l'absence d'exposition des services d'administration.
- [ ] Mettre en service le routeur applicatif.
- [ ] Vérifier la coexistence avec la page de maintenance.
- [ ] Supprimer les exceptions de routage temporaires devenues inutiles.
- [ ] Mettre en place les contrôles de disponibilité.
- [ ] Vérifier les sauvegardes et la possibilité de restauration des données applicatives.

**Critère de clôture :** ElpisDD est accessible via son domaine en HTTPS, les données sont restaurables et seuls les services prévus sont exposés.

Les évolutions fonctionnelles d'ElpisDD sont suivies dans son propre dépôt.

## Phase 9 — Rôle bootstrap

**État : à finaliser**

- [ ] Définir les prérequis minimaux après installation ou réinstallation d'une machine.
- [ ] Distinguer les particularités des VPS, serveurs internes et équipements ARM64.
- [ ] Mettre en place le compte administrateur.
- [ ] Déployer les clés SSH et configurer sudo.
- [ ] Vérifier la disponibilité de Python.
- [ ] Vérifier l'accès administrateur avant tout durcissement susceptible de fermer l'accès initial.
- [ ] Enchaîner automatiquement les rôles dans l'ordre requis.
- [ ] Gérer les premières exécutions et les dépendances manquantes.
- [ ] Gérer les éventuels redémarrages.
- [ ] Documenter les procédures de récupération via la console de l'hébergeur ou l'accès local.

**Critère de clôture :** une installation vierge compatible rejoint l'inventaire et peut être configurée sans reprendre manuellement les tâches déjà automatisées.

Les étapes liées à l'installation du système et à la connectivité réseau initiale peuvent rester externes au bootstrap lorsqu'elles dépendent du matériel ou de l'hébergeur.

## Phase 10 — Rôle audit et supervision

**État : à développer progressivement**

### Audit système

- [x] Réaliser un premier audit manuel avec Lynis sur Aegis.
- [ ] Automatiser les vérifications des accès SSH, des utilisateurs et des privilèges.
- [ ] Contrôler AppArmor, les paramètres sysctl, UFW et les ports exposés.
- [ ] Vérifier les mises à jour, Ubuntu Pro et Livepatch lorsque configurés.
- [ ] Contrôler WireGuard, les routes et les services systemd.
- [ ] Contrôler Docker et les règles de filtrage associées.
- [ ] Vérifier la configuration et l'occupation des journaux.
- [ ] Intégrer Lynis et les contrôles d'intégrité pertinents.
- [ ] Évaluer l'intérêt d'auditd selon le périmètre des machines.
- [ ] Produire un rapport lisible sans modifier l'état du serveur.
- [ ] Contrôler la conformité après redémarrage.

### Supervision

- [x] Mettre en place une première supervision externe des tâches planifiées avec Healthchecks.io pour la sauvegarde PostgreSQL.
- [ ] Confirmer la livraison des alertes d'échec et de silence.
- [ ] Mettre en place Upptime via GitHub Actions pour surveiller les points d'entrée HTTPS publics.
- [ ] Prévoir une sonde IPv4/IPv6 depuis un point indépendant.
- [ ] Surveiller la disponibilité, la latence et les pertes réseau.
- [ ] Prévoir une supervision des services DNS et WireGuard.
- [ ] Surveiller la capacité de stockage des serveurs.
- [ ] Surveiller la disponibilité des sauvegardes.
- [ ] Définir une politique d'alerte évitant les faux positifs lors d'une indisponibilité transitoire.

**Critère de clôture :** l'audit détecte les écarts connus, distingue les incidents externes des erreurs de configuration et permet de contrôler le socle sans le modifier.

La supervision doit permettre d'identifier les indisponibilités significatives sans introduire une complexité disproportionnée.

## Phase 11 — Sauvegardes et reconstruction intégrale

**État : partiellement validée pour les sauvegardes PostgreSQL ; reconstruction complète à éprouver**

### Stratégie de sauvegarde

| Niveau | Emplacement | État |
| --- | --- | --- |
| 1 | Sauvegardes locales sur Aegis | ✅ Fonctionnel |
| 2 | Sauvegardes chiffrées externalisées vers le bucket | ⏳ À mettre en place |
| 3 | Copie indépendante sur Aetherion v2 | ⏳ À mettre en place |

- [x] Mettre en place les sauvegardes logiques PostgreSQL locales.
- [x] Vérifier l'intégrité des archives.
- [x] Tester une restauration isolée sur des données témoins.
- [ ] Finaliser et activer la rétention automatique.
- [ ] Mettre en place le chiffrement des archives destinées à l'externalisation.
- [ ] Externaliser les sauvegardes vers le bucket.
- [ ] Prévoir une copie indépendante sur Aetherion v2.
- [ ] Vérifier les sauvegardes chiffrées des inventaires, du Vault et des clés.
- [ ] Définir la sauvegarde des données et configurations applicatives.
- [ ] Définir la politique de sauvegarde des services internes.
- [ ] Tester la récupération d'une sauvegarde externalisée.
- [ ] Définir les objectifs RPO et RTO adaptés.

### Reconstruction

- [ ] Préparer un environnement de test ou une réinstallation planifiée.
- [ ] Vérifier la disponibilité des moyens d'accès de secours.
- [ ] Vérifier la disponibilité des inventaires privés et des secrets nécessaires.
- [ ] Exécuter le bootstrap et les playbooks nécessaires.
- [ ] Vérifier la configuration système et la sécurité.
- [ ] Vérifier le réseau, le tunnel WireGuard et la résolution DNS selon la fonction de la machine.
- [ ] Vérifier Docker et les services applicatifs lorsque nécessaires.
- [ ] Redémarrer la machine reconstruite.
- [ ] Rejouer les playbooks et confirmer l'idempotence globale.
- [ ] Effectuer une restauration applicative contrôlée.
- [ ] Documenter les étapes, les prérequis et les procédures de retour arrière.
- [ ] Valider la procédure avant toute utilisation pour une restauration de production.

La reconstruction du système et la restauration des données sont deux procédures complémentaires.

La présence du dépôt Git ne suffit pas à elle seule à récupérer les services.

**Critère de clôture :** une machine LabSpace peut être reconstruite et ses services restaurés à partir des configurations versionnées, des données privées protégées et des sauvegardes disponibles.

---

## Points de vigilance

| Sujet | État | Action prévue |
| --- | --- | --- |
| Dépendance d'Aetherion v1 au poste principal | Temporaire | Migrer vers Aetherion v2. |
| Stabilité DNS et WireGuard sur Nexus v2 | Fonctionnelle | Confirmer la persistance après redémarrage. |
| Compatibilité des rôles Ubuntu et Debian | Partielle | Adapter les rôles selon les besoins réels. |
| Inventaires privés et Git worktrees | Organisation en cours | Documenter une source privée commune. |
| Connectivité IPv6 publique d'Aegis | Rétablie, à surveiller | Sonde indépendante et diagnostic si les interruptions réapparaissent. |
| Déploiement sur un système vierge | Non éprouvé intégralement | Tester la reconstruction complète. |
| Filtrage Docker | V1 validée sur Aegis | Adapter aux serveurs internes et contrôler les nouvelles exceptions. |
| Rétention PostgreSQL | Simulation validée | Valider le verrou partagé et la suppression hors production avant activation. |
| Sauvegardes locales | Validées sur données témoins | Externaliser et tester la restauration des données applicatives. |
| Mises à jour de dépôts tiers | À définir | Déterminer la politique de maintenance des paquets et des images. |
| Accès SSH et YubiKey | En cours d'intégration | Conserver une stratégie de récupération indépendante. |
| Complexité de l'infrastructure | À maîtriser | Éviter de retarder ElpisDD pour des améliorations non indispensables. |

## Orientations à long terme

Les pistes suivantes sont identifiées, mais ne constituent pas des engagements immédiats :

- Passerelle réseau indépendante de la box de l'opérateur.
- Gestion du DHCP par l'infrastructure LabSpace.
- Segmentation du réseau local.
- Redondance des services DNS.
- Administration centralisée de l'ensemble des machines.
- Amélioration de la supervision et de la gestion des alertes.
- Redondance de certains services publics.
- Automatisation avancée des opérations de maintenance et de reconstruction.

Ces évolutions seront étudiées selon les besoins, les ressources disponibles et les risques réellement identifiés.

## Philosophie d'évolution

LabSpace doit rester une infrastructure :

- Reproductible.
- Documentée.
- Sécurisée.
- Maintenable.
- Évolutive.
- Adaptée aux ressources disponibles.

L'automatisation doit simplifier l'exploitation et réduire les interventions manuelles, sans devenir une source permanente de complexité.

La validation fonctionnelle d'un équipement permet de poursuivre les autres chantiers, même lorsque des améliorations secondaires restent possibles.

L'objectif final est de disposer d'une infrastructure fiable au service des projets LabSpace, et non de retarder indéfiniment leur développement en recherchant une configuration parfaite.