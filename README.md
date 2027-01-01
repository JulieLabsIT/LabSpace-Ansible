# LabSpace Ansible

**Automatisation, sécurisation et reconstruction de l'infrastructure LabSpace.**

LabSpace Ansible centralise la configuration des serveurs et équipements de LabSpace à l'aide d'Ansible. Son objectif est de transformer une installation Ubuntu vierge en un environnement sécurisé, opérationnel et reproductible, avec un minimum d'interventions manuelles.

> **État du projet — 29 décembre 2026 :** le socle système, réseau et Docker est validé en V1 sur l'infrastructure existante. Traefik, la page de maintenance publique et PostgreSQL 18 sont opérationnels sur Aegis. Les sauvegardes, la restauration isolée et la supervision externe des sauvegardes ont été éprouvées ; la suppression automatique des anciennes sauvegardes reste à valider. La priorité est la migration d'ElpisDD.

[Guides pratiques](docs/howto/README.md) · [Roadmap](ROADMAP.md) · [Changelog](CHANGELOG.md)

## Architecture

| Machine | Identifiant Ansible | Fonction |
| --- | --- | --- |
| Aetherion | Contrôleur Ansible | Administration, exécution des playbooks et hébergement local de LabSpace. |
| Aegis | `vps01` | VPS Ubuntu 26.04 LTS, destiné à l'hébergement des services publics. |
| Nexus | `nexus` | DNS local et passerelle WireGuard entre Aegis et le réseau LabSpace. |

```mermaid
flowchart LR
    A["Aetherion<br/>Contrôleur Ansible"] -->|SSH / Ansible| V["Aegis<br/>vps01"]
    A -->|SSH / Ansible| N["Nexus<br/>Passerelle LAN"]
    V <-->|WireGuard| N
    I["Internet"] --> C["Cloudflare"]
    C -->|"HTTPS / mTLS"| T["Traefik sur Aegis"]
    V --- T
    T --> M["Page de maintenance"]
    T -.-> E["ElpisDD - à déployer"]
    E -.-> P["PostgreSQL 18 - réseau interne"]
    V --- P
    P --> B["Sauvegardes locales"]
    B -->|"Signaux de sauvegarde"| H["Healthchecks.io - externe"]
```

Les services publics passent par Cloudflare et Traefik. PostgreSQL est isolé sur un réseau Docker interne dédié et ne publie aucun port sur l'hôte. ElpisDD reste à migrer depuis Aetherion ; la page de maintenance est actuellement accessible.

## Principes de conception

- **Reproductibilité** : centraliser les paramètres dans les rôles, les templates et les inventaires.
- **Idempotence** : appliquer uniquement les changements nécessaires.
- **Sécurité** : limiter les accès, les privilèges et les ports exposés.
- **Modularité** : permettre le déploiement et la maintenance d'un rôle indépendamment des autres.
- **Validation** : simuler les modifications, contrôler l'état réel et vérifier la persistance après redémarrage.
- **Séparation des secrets** : conserver les données sensibles hors du dépôt Git et utiliser Ansible Vault.

## Configuration de Nexus

Le [guide DNS de Nexus](docs/howto/nexus-dns.md) décrit le bloc `lan` de `configure.yml`. Le [guide journald](docs/howto/nexus-journald.md) explique comment activer le stockage persistant des journaux. Utilise `--limit nexus` pour isoler le serveur local et `--limit vps01` pour isoler Aegis. Sans limite, les deux groupes sont concernés.

## État des rôles

| Rôle | Mission | État |
| --- | --- | --- |
| [common](roles/common/) | Configuration et prérequis communs du système. | ✅ Validé V1 |
| [users](roles/users/) | Utilisateurs, groupes et privilèges. | ✅ Validé V1 |
| [ssh](roles/ssh/) | Sécurisation d'OpenSSH et accès par clé. | ✅ Validé V1 |
| [firewall](roles/firewall/) | Politique UFW, filtrage IPv4/IPv6 et flux routés. | ✅ Validé V1 |
| [hardening](roles/hardening/) | AppArmor et durcissement des paramètres du noyau. | ✅ Validé V1 |
| [updates](roles/updates/) | Maintenance APT, mises à jour automatiques, Ubuntu Pro et Livepatch. | ✅ Validé V1 |
| [logging](roles/logging/) | Journal système persistant et limites de stockage avec journald. | À valider sur Nexus |
| [dns](roles/dns/) | DNS du LAN avec dnsmasq et gestion facultative du résolveur NetworkManager. | À valider sur Nexus |
| [wireguard](roles/wireguard/) | Tunnel privé entre Aegis et Nexus et gestion du routage nécessaire. | ✅ Validé V1 |
| [docker](roles/docker/) | Installation, configuration, sécurisation réseau et validation de Docker. | ✅ Validé V1 |
| [traefik](roles/traefik/) | Reverse proxy, ACME DNS-01, certificats wildcard, filtrage Cloudflare et authentification mutuelle TLS. | ✅ Validé V1 |
| [postgresql](roles/postgresql/) | PostgreSQL 18, réseau interne, sauvegardes, restauration isolée et suivi des tâches. | ✅ Service validé V1 ; rétention en simulation |
| `bootstrap` | Initialisation automatisée d'un VPS vierge. | ⏳ À finaliser |
| `audit` | Audit système, réseau, sécurité et conformité. | ⏳ À développer |

La mention « Validé V1 » signifie que le rôle a été éprouvé sur l'infrastructure existante. Elle ne constitue pas encore une validation de reconstruction complète ni un audit de sécurité exhaustif. Les huit rôles du socle initial sont validés ; `bootstrap` et `audit` restent à finaliser. Les rôles applicatifs sont suivis séparément.

## Organisation du dépôt

```text
LabSpace-Ansible/
├── ansible.cfg
├── requirements.yml
├── requirements-git.yml
├── docs/
│   └── howto/
├── inventories/
│   ├── production/
│   │   ├── hosts.example.yml
│   │   ├── hosts.yml          # Privé, non versionné
│   │   ├── group_vars/        # Privé, non versionné
│   │   └── host_vars/         # Privé, non versionné
│   └── staging/
├── playbooks/
│   ├── preflight.yml
│   ├── configure.yml
│   ├── wireguard.yml
│   ├── traefik.yml
│   └── postgresql.yml
├── services/
│   └── maintenance/
└── roles/
    ├── common/
    ├── users/
    ├── ssh/
    ├── firewall/
    ├── hardening/
    ├── updates/
    ├── logging/
    ├── dns/
    ├── wireguard/
    ├── docker/
    ├── traefik/
    └── postgresql/
```

## Démarrage rapide

Les commandes suivantes sont à exécuter depuis la racine du dépôt sur le contrôleur Ansible.

### 1. Préparer l'environnement

- Installer Ansible et les collections déclarées dans `requirements.yml`. Le fichier `requirements-git.yml` constitue une alternative lorsque Galaxy est indisponible.
- Préparer l'inventaire de production à partir de `inventories/production/hosts.example.yml`.
- Configurer les variables privées, les clés SSH et l'accès au Vault.
- Vérifier l'accès administrateur aux machines cibles.

Consulter les guides [Inventaire](docs/howto/inventaire.md) et [Première exécution](docs/howto/premiere-execution.md) avant de poursuivre.

### 2. Vérifier la connexion

```bash
ansible-inventory --graph
ansible vps01 -m ansible.builtin.ping
ansible vps01 -b -m ansible.builtin.command -a "id -u"
```

La dernière commande doit retourner `0`, confirmant le fonctionnement de l'élévation des privilèges.

### 3. Simuler la configuration

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --check --diff
```

Le mode check simule les changements lorsque les modules le permettent. Certaines validations de l'état réel sont volontairement ignorées en simulation.

### 4. Appliquer la configuration

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --diff
```

Pour isoler un rôle, utiliser ses tags :

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --tags docker --check --diff
ansible-playbook playbooks/configure.yml --limit vps01 --tags docker --diff
```

### 5. Déployer le réseau privé

```bash
ansible-playbook playbooks/wireguard.yml --check --diff
ansible-playbook playbooks/wireguard.yml --diff
```

Le playbook WireGuard nécessite la préparation préalable des variables et des clés de chaque pair.

### 6. Déployer le reverse proxy et PostgreSQL

Après validation du socle Docker et préparation des variables privées :

```bash
ansible-playbook playbooks/traefik.yml --limit vps01 --check --diff
ansible-playbook playbooks/traefik.yml --limit vps01 --diff

ansible-playbook playbooks/postgresql.yml --limit vps01 --check --diff
ansible-playbook playbooks/postgresql.yml --limit vps01 --diff
```

Traefik requiert les paramètres Cloudflare, ACME et les autorités de certification AOP. PostgreSQL utilise une image personnalisée publiée sur GHCR, épinglée par digest ; le jeton de lecture est requis pour son téléchargement lorsqu'elle est absente. Les secrets sont préparés via Vault.

## Sécurité et maintenance

Le socle et les services actuellement déployés sur Aegis comprennent :

- OpenSSH sécurisé, règles UFW et durcissement AppArmor/sysctl.
- Mises à jour automatiques et services Ubuntu Pro configurés selon l'inventaire.
- Tunnel WireGuard vers Nexus.
- Docker Engine issu du dépôt officiel, avec rotation des journaux, Live Restore et restriction des privilèges par défaut.
- Publication des ports Docker limitée à localhost par défaut et filtrage personnalisé des flux entrants vers les bridges Docker standards en IPv4 et IPv6.
- Traefik avec socket-proxy Docker à accès restreint, découverte explicite des services, DNS-01 Cloudflare et certificats Let's Encrypt couvrant les deux zones et leurs sous-domaines de premier niveau.
- HTTPS seul à l'origine publique, accès TCP/443 limité aux plages Cloudflare autorisées, TLS 1.3, SNI strict et politiques AOP personnalisées par zone (certificats clients vérifiés).
- Redirection HTTP vers HTTPS gérée en périphérie par Cloudflare ; adresses clientes transmises via les en-têtes des proxys de confiance.
- PostgreSQL 18 sur `labspace-db` (réseau interne), sans publication de 5432, authentification SCRAM pour les connexions applicatives et administration locale via peer.
- Fichiers de configuration sous `/etc/labspace/compose/`, données PostgreSQL persistantes et secrets protégés ; unités systemd pour le cycle de vie des services.

**La publication d'un service public doit être volontaire et documentée.** Le filtrage Docker ne remplace pas UFW pour les services de l'hôte et ne couvre pas à lui seul tous les modes réseau des conteneurs.

Les secrets en clair, clés privées, jetons, mots de passe et inventaires réels ne doivent pas être ajoutés au dépôt, même lorsqu'il est privé. Les variables sensibles sont conservées dans le Vault et les fichiers privés exclus du suivi Git. Les données nécessaires à une restauration doivent être sauvegardées séparément et protégées.

## Sauvegardes et supervision PostgreSQL

| Élément | Configuration |
| --- | --- |
| Répertoire | `/var/backups/labspace/postgresql/` |
| Contenu | Objets globaux SQL, archive personnalisée par base, métadonnées et manifeste SHA-256 |
| Protection | Répertoires 0700, fichiers 0600, verrou flock et publication atomique |
| Service | `labspace-postgresql-backup.service` |
| Timer | `labspace-postgresql-backup.timer`, tous les jours à 03:15 Europe/Paris |
| Restauration | Conteneur temporaire avec la même image, réseau `none`, volume indépendant |
| Supervision | Healthchecks.io : signaux de démarrage, réussite et échec ; alerte attendue en cas de silence |
| Rétention | 14 jours, au moins 3 sauvegardes protégées ; mode simulation validé, suppression à valider |

Commandes d'exploitation depuis Aetherion :

```bash
# Exécuter une sauvegarde et consulter le résultat.
ansible vps01 -b -m ansible.builtin.command \
    -a "systemctl start labspace-postgresql-backup.service"

ansible vps01 -b -m ansible.builtin.command \
    -a "journalctl -u labspace-postgresql-backup.service -n 50 --no-pager"

# Consulter la prochaine exécution.
ansible vps01 -b -m ansible.builtin.command \
    -a "systemctl list-timers --all labspace-postgresql-backup.timer"

# Simuler la rétention sans supprimer de sauvegarde.
ansible vps01 -b -m ansible.builtin.command \
    -a "/usr/local/sbin/labspace-postgresql-backup-retention --dry-run"
```

Pour tester une restauration, exécuter `/usr/local/sbin/labspace-postgresql-restore-test` avec le chemin absolu d'une sauvegarde publiée. Un test avec la base témoin `labspace_backup_probe` a récupéré la valeur `1|LabSpace-restore-ok` puis supprimé le conteneur temporaire et son volume. Ce test ne modifie pas la base de production.

La sonde Healthchecks a reçu les signaux `start` et `success` lors d'une exécution manuelle du service. Le secret de la sonde est protégé par Ansible Vault ; les erreurs de transmission n'interrompent pas la sauvegarde. La réception effective d'une alerte d'échec et le premier déclenchement nocturne restent à vérifier.

**Limites actuelles :** les sauvegardes sont locales au VPS, sans copie externalisée ni récupération à un instant précis (PITR). Ne pas activer la suppression réelle avant d'avoir éprouvé le traitement d'une archive expirée et ajouté le verrou partagé au test de restauration.

## Processus de validation

Chaque évolution suit la même démarche :

1. Vérification des prérequis et simulation avec `--check --diff`.
2. Application réelle avec `--diff`.
3. Contrôles fonctionnels et de sécurité via Ansible.
4. Nouvelle exécution pour vérifier l'idempotence.
5. Contrôle de persistance après redémarrage lorsque nécessaire.

Un déploiement déjà conforme doit normalement produire `changed=0`, `unreachable=0` et `failed=0`. Des opérations de maintenance, comme le rafraîchissement du cache APT, peuvent toutefois produire un changement légitime.

**Dernière validation Docker sur Aegis :**

```text
vps01 : ok=36 changed=0 unreachable=0 failed=0 skipped=1
```

Le filtrage a été testé en conditions réelles en IPv4 et IPv6, puis contrôlé après rechargement d'UFW et redémarrage complet du VPS. WireGuard est également opérationnel après redémarrage.

**Validations du 29 décembre 2026 sur Aegis :**

| Périmètre | Résultat |
| --- | --- |
| Traefik | `ok=35 changed=0 unreachable=0 failed=0 skipped=1` |
| PostgreSQL après reboot (avant ajout des sauvegardes) | `ok=31 changed=0 unreachable=0 failed=0 skipped=23` |
| Sauvegarde planifiée, avant ajout de la supervision/rétention | `ok=36 changed=0 unreachable=0 failed=0 skipped=23` |
| Déploiement de la rétention (simulation) | `ok=41 changed=3 unreachable=0 failed=0 skipped=23` |

Le redémarrage d'Aegis a conservé le même identifiant de cluster PostgreSQL ainsi que les services attendus. Les sondes HTTPS des deux zones répondent, les connexions directes sans certificat client ou avec un certificat non approuvé ont été rejetées, et la page de maintenance est accessible. La dernière extension du rôle PostgreSQL doit encore être rejouée pour confirmer son idempotence globale.

## Roadmap

- [x] Fondation Ansible et inventaire.
- [x] Configuration et sécurisation du système.
- [x] Mises à jour et maintenance.
- [x] Réseau privé WireGuard.
- [x] Installation et sécurisation de Docker.
- [x] Traefik, Cloudflare, certificats wildcard et AOP personnalisé.
- [x] Page de maintenance publique.
- [x] PostgreSQL 18 isolé et démarrage automatique.
- [x] Sauvegarde logique, restauration réelle en isolation et timer quotidien.
- [x] Supervision externe des sauvegardes avec Healthchecks.io.
- [ ] Finaliser la rétention : verrou partagé, test de suppression en isolation et activation.
- [ ] **Priorité : migration progressive d'ElpisDD** (rôles SQL, données, application, secrets, tests et retour arrière).
- [ ] Sondes HTTP externes Upptime et contrôle de la livraison des alertes.
- [ ] Sauvegarde externalisée chiffrée vers le bucket, puis copie indépendante vers Aetherion v2.
- [ ] Finalisation du rôle `bootstrap`.
- [ ] Développement du rôle `audit` et audit global après redémarrage.
- [ ] Mise en place d'une sonde de supervision IPv4/IPv6.
- [ ] Test complet de reconstruction sur un VPS vierge.

> **Point de vigilance :** la connectivité IPv6 publique d'Aegis a présenté des interruptions intermittentes lors des tests. La politique de filtrage Docker a été validée, mais la stabilité du réseau reste à surveiller.

## Documentation

- [Guides pratiques](docs/howto/README.md)
- [Gestion de l'inventaire](docs/howto/inventaire.md)
- [Première exécution](docs/howto/premiere-execution.md)
- [Organisation et utilisation des rôles](docs/howto/roles.md)
- [Déploiement de PostgreSQL 18](docs/howto/postgresql.md)
- [Sauvegardes PostgreSQL et test de restauration](docs/howto/postgresql-sauvegardes.md)

## Reconstruction et restauration

L'objectif final est de pouvoir réinstaller un VPS, retrouver son accès administrateur, puis reconstruire automatiquement son socle système et réseau.

Ansible ne remplace pas une stratégie de sauvegarde : les inventaires privés, les secrets Vault, les clés, les données applicatives, les bases de données et les volumes doivent faire l'objet d'une procédure de sauvegarde et de restauration distincte.

La restauration logique PostgreSQL a été validée sur une instance isolée et des données témoins ; la restauration d'ElpisDD, la conservation externalisée et la reconstruction intégrale sur une installation vierge restent à éprouver avant de considérer le plan de reprise d'activité comme validé.
