# Roadmap — LabSpace Ansible

[Accueil du projet](README.md) · [Changelog](CHANGELOG.md)

**Dernière actualisation : 29 décembre 2026**

## Objectif

Pouvoir reconstruire, à partir d'une installation Ubuntu vierge, le socle système, réseau et conteneurs d'un VPS LabSpace de manière sécurisée, reproductible et idempotente, avec le minimum d'interventions manuelles.

### Avancement du socle Ansible

**Socle initial : 8 rôles sur 10 validés en V1.** Traefik et PostgreSQL disposent également d'une validation fonctionnelle sur Aegis ; la rétention PostgreSQL reste en simulation. La priorité opérationnelle est désormais ElpisDD.

| Rôle | État | Périmètre de validation |
| --- | --- | --- |
| `common` | ✅ Validé | Système existant, prérequis communs. |
| `users` | ✅ Validé | Comptes et privilèges sur Aegis. |
| `ssh` | ✅ Validé | Accès par clé et sécurisation du service. |
| `firewall` | ✅ Validé | UFW et règles de filtrage déclaratives. |
| `hardening` | ✅ Validé | AppArmor et sysctl ; audit global après reboot à compléter. |
| `updates` | ✅ Validé | Maintenance APT, Ubuntu Pro, ESM et Livepatch. |
| `wireguard` | ✅ Validé | Tunnel Aegis–Nexus, routage testé et démarrage restauré côté Aegis. |
| `docker` | ✅ Validé | Installation, sécurisation, filtrage, idempotence et persistance après reboot. |
| `bootstrap` | ⏳ À finaliser | Initialisation d'un VPS vierge. |
| `audit` | ⏳ À développer | Contrôle indépendant de l'état et de la conformité. |

Ce bilan porte uniquement sur les dix rôles du socle initial. Les services de production et la reconstruction complète sont suivis séparément.

## Phase 1 — Fondation Ansible

**État : terminée**

- [x] Installer Ansible sur Aetherion.
- [x] Créer le dépôt LabSpace-Ansible et son arborescence.
- [x] Mettre en place les inventaires et la séparation des variables privées.
- [x] Configurer Ansible Vault et l'authentification SSH par clé.
- [x] Valider la connectivité et l'élévation des privilèges.
- [x] Versionner le projet dans un dépôt GitHub privé.

## Phase 2 — Configuration et sécurisation système

**État : validée sur Aegis existant**

- [x] Configurer les prérequis communs et les comptes administrateurs.
- [x] Sécuriser OpenSSH.
- [x] Configurer les règles et politiques UFW.
- [x] Activer AppArmor.
- [x] Déployer les paramètres sysctl de durcissement.
- [x] Configurer les mises à jour automatiques, les timers APT et la maintenance des paquets.
- [x] Automatiser le rattachement Ubuntu Pro et l'activation d'ESM/Livepatch lorsque prévus par l'inventaire.
- [x] Vérifier l'idempotence de chaque rôle.
- [ ] Confirmer l'ensemble des paramètres de sécurité et de maintenance lors de l'audit global après redémarrage.
- [ ] Documenter une politique de mise à jour des paquets provenant de dépôts tiers, notamment Docker.

**Critère de clôture définitive :** configuration reconduite sans intervention manuelle sur un VPS neuf, avec accès administrateur et contrôles de sécurité conformes.

## Phase 3 — Réseau privé WireGuard

**État : V1 validée**

- [x] Déployer WireGuard sur Aegis et Nexus.
- [x] Définir les adresses et pairs via l'inventaire.
- [x] Protéger les clés privées dans le Vault et vérifier la cohérence des paires de clés.
- [x] Mettre en service le tunnel et contrôler les handshakes.
- [x] Vérifier les communications bidirectionnelles.
- [x] Tester le routage nécessaire entre Aegis et le LAN LabSpace.
- [x] Écarter les conflits liés aux plages privées utilisées par le réseau de l'opérateur.
- [x] Vérifier l'idempotence et le démarrage automatique de WireGuard côté Aegis.
- [ ] Confirmer la persistance du routage voulu après redémarrage des équipements concernés.
- [ ] Supprimer les exceptions temporaires liées à l'ancien chemin d'exposition d'ElpisDD dès qu'elles ne sont plus nécessaires.

**Critère de clôture définitive :** tunnel et flux strictement autorisés opérationnels après reconstruction d'Aegis, sans ouverture injustifiée du LAN.

## Phase 4 — Socle Docker

**État : V1 validée le 28 décembre 2026**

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
- [ ] Finaliser la documentation spécifique du rôle Docker.
- [ ] Définir la politique de mise à niveau et la stratégie de versions des paquets Docker.

**Dernière validation constatée :**

```text
vps01 : ok=36 changed=0 unreachable=0 failed=0 skipped=1
```

## Phase 5 — Reverse proxy et services publics

**État : Traefik et la page de maintenance opérationnels ; ElpisDD à migrer**

### Traefik

- [x] Définir le modèle de déploiement et la topologie réseau des conteneurs.
- [x] Préparer le réseau Docker proxy et le socket-proxy isolé.
- [x] Définir les exceptions explicites pour HTTPS en IPv4, limitées aux plages Cloudflare, à l'IP de Traefik et au port d'origine.
- [x] Configurer le DNS Cloudflare et les certificats Let's Encrypt wildcard via DNS-01, en staging puis en production.
- [x] Limiter les privilèges du reverse proxy et son accès à l'API Docker.
- [x] Appliquer TLS 1.3, SNI strict, deux politiques AOP personnalisées et le rejet des certificats clients absents ou non approuvés.
- [x] Tester les sondes HTTPS des deux zones et la redirection HTTP vers HTTPS côté Cloudflare ; fermer la publication HTTP à l'origine.
- [x] Publier la page de maintenance et vérifier le redémarrage de Traefik, du socket-proxy et du conteneur de maintenance.
- [x] Vérifier l'idempotence du rôle Traefik.
- [ ] Documenter le déploiement et vérifier le renouvellement des certificats en conditions réelles.
- [ ] Surveiller la stabilité de l'IPv6 publique et décider si une entrée IPv6 directe à l'origine est nécessaire. Le trajet client–Cloudflare peut déjà utiliser IPv6 ; le trajet Cloudflare–Aegis observé utilise IPv4.

### PostgreSQL 18 et sauvegardes

- [x] Déployer l'image PostgreSQL personnalisée GHCR par digest avec authentification temporaire et suppression des identifiants.
- [x] Créer le réseau interne `labspace-db` et conserver la base sans port publié.
- [x] Déployer les configurations, le stockage persistant, les secrets et le service systemd.
- [x] Vérifier la configuration active, les règles HBA, le rejet du compte postgres via TCP et la persistance de l'identifiant de cluster après reboot.
- [x] Déployer une sauvegarde logique par base et des objets globaux, avec contrôle d'intégrité et publication atomique.
- [x] Restaurer les archives dans une instance jetable et retrouver la donnée témoin.
- [x] Déployer et vérifier le service de sauvegarde et le timer quotidien à 03:15 Europe/Paris.
- [x] Superviser les sauvegardes via Healthchecks.io ; vérifier les signaux start et success.
- [x] Déployer et simuler la politique de rétention de 14 jours, minimum trois sauvegardes.
- [ ] Ajouter le verrou partagé au script de restauration et éprouver la suppression d'une archive expirée dans un environnement temporaire, puis activer la rétention.
- [ ] Vérifier la livraison d'une alerte d'échec et le déclenchement nocturne réel.
- [ ] Rejouer le rôle complet pour confirmer l'idempotence après la dernière extension.
- [ ] Prévoir des restaurations périodiques et la surveillance de la capacité de stockage.

**Critère de clôture :** sauvegarde et restauration éprouvées, rétention validée, alertes opérationnelles. L'externalisation est suivie dans la phase de reprise d'activité.

### Migration d'ElpisDD — priorité immédiate

- [ ] Faire l'inventaire des conteneurs, volumes, données et secrets à migrer.
- [ ] Produire et vérifier les sauvegardes de la base ElpisDD et des données applicatives avant la migration.
- [ ] Créer les rôles SQL et la base dédiés à ElpisDD ; attribuer le minimum de privilèges.
- [ ] Déployer les images et services nécessaires sur Aegis.
- [ ] Restaurer les données et tester l'application avant la bascule publique.
- [ ] Prévoir un retour arrière en cas d'échec.
- [ ] Effectuer la bascule et retirer les règles de routage temporaires devenues inutiles.
- [ ] Vérifier que les services non publics (base de données, administration et services internes) ne sont pas exposés.

**Critère de clôture :** ElpisDD est accessible via son domaine en HTTPS, les données sont restaurables et seuls les services prévus sont exposés.

## Phase 6 — Rôle bootstrap

**État : à finaliser**

- [ ] Définir les prérequis minimaux après réinstallation chez l'hébergeur.
- [ ] Mettre en place le compte administrateur.
- [ ] Déployer les clés SSH et configurer sudo.
- [ ] Vérifier l'accès administrateur avant tout durcissement susceptible de fermer l'accès initial.
- [ ] Enchaîner automatiquement les rôles dans l'ordre requis.
- [ ] Gérer les premières exécutions, les dépendances manquantes et les éventuels redémarrages.
- [ ] Documenter la procédure de récupération via la console de l'hébergeur.

**Critère de clôture :** une installation Ubuntu vierge rejoint l'inventaire et peut être configurée sans reprendre manuellement les tâches déjà automatisées.

## Phase 7 — Rôle audit et supervision

**État : à développer**

- [ ] Vérifier les accès SSH, les utilisateurs et les privilèges.
- [ ] Contrôler AppArmor, les paramètres sysctl, UFW et les ports exposés.
- [ ] Vérifier les mises à jour, Ubuntu Pro et Livepatch lorsque configurés.
- [ ] Contrôler WireGuard, les routes, les services systemd et Docker.
- [ ] Intégrer un audit Lynis et les contrôles d'intégrité pertinents.
- [ ] Produire un rapport lisible sans modifier l'état du serveur.
- [ ] Contrôler la conformité après redémarrage.
- [x] Mettre en place une première supervision externe des tâches planifiées (Healthchecks.io pour la sauvegarde PostgreSQL).
- [ ] Mettre en place Upptime via GitHub Actions pour surveiller les points d'entrée HTTPS publics, sans exposer de service supplémentaire.
- [ ] Prévoir une sonde IPv4/IPv6 depuis un point indépendant : disponibilité, latence, pertes et historique des incidents.
- [ ] Définir une politique d'alerte évitant les faux positifs lors d'une indisponibilité transitoire.

**Critère de clôture :** l'audit détecte les écarts connus, distingue les incidents externes des erreurs de configuration et permet de contrôler le socle sans le modifier.

## Phase 8 — Validation de la reconstruction intégrale

**État : à faire**

- [ ] Vérifier les sauvegardes chiffrées des inventaires, du Vault, des clés et des données applicatives.
- [ ] Externaliser les sauvegardes PostgreSQL chiffrées vers le bucket (niveau 2), puis prévoir une copie indépendante sur Aetherion v2 (niveau 3).
- [ ] Tester la récupération d'une sauvegarde externalisée et définir les objectifs RPO/RTO adaptés.
- [ ] Préparer un VPS de test ou une réinstallation planifiée, avec accès à la console de secours.
- [ ] Exécuter le bootstrap et l'ensemble des playbooks nécessaires.
- [ ] Vérifier la sécurité, le réseau, le tunnel WireGuard et Docker.
- [ ] Redémarrer le VPS.
- [ ] Rejouer les playbooks et confirmer l'idempotence globale.
- [ ] Effectuer une restauration applicative contrôlée.
- [ ] Documenter les étapes, les prérequis et les procédures de retour arrière.
- [ ] Valider la procédure avant toute utilisation pour une restauration de production.

La reconstruction du système et la restauration des données sont deux procédures complémentaires : la présence du dépôt Git ne suffit pas à elle seule à récupérer les services.

## Points de vigilance

| Sujet | État | Action prévue |
| --- | --- | --- |
| Instabilité IPv6 publique d'Aegis | À surveiller | Sonde indépendante et diagnostic NDP/routage si les interruptions persistent. |
| Déploiement sur Ubuntu vierge | Non éprouvé | Test complet de reconstruction. |
| Filtrage Docker | V1 validée, exception Traefik HTTPS testée | Contrôler les nouvelles exceptions et les modes réseau hors bridges standards. |
| Rétention PostgreSQL | Simulation validée | Tester l'expiration et la suppression hors production ; activer après ajout du verrou partagé. |
| Sauvegardes locales | Validées sur données témoins | Externaliser et tester la restauration des données applicatives après migration. |
| Mises à jour de dépôts tiers | À définir | Déterminer la politique de maintenance des paquets et des images. |

