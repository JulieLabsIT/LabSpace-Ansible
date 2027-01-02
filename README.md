# LabSpace Ansible

**Automatisation, sécurisation et reconstruction de l'infrastructure LabSpace.**

LabSpace Ansible centralise la configuration des serveurs et équipements de LabSpace à l'aide d'Ansible. Son objectif est de transformer une installation Linux vierge en un environnement sécurisé, opérationnel et reproductible, avec un minimum d'interventions manuelles.

Le projet prend progressivement en charge une infrastructure hétérogène composée de serveurs Ubuntu, Debian, de machines virtuelles, de serveurs physiques et d'équipements ARM64.

> **État du projet.** Le socle système, réseau et Docker est validé en V1 sur Aegis. Traefik, la page de maintenance publique et PostgreSQL 18 sont opérationnels. Nexus v2 assure le DNS local, la journalisation persistante et la passerelle WireGuard. La préparation d'Aetherion v2 est en cours. Le chantier couvre la session sudo temporaire et l'extension du bloc LAN avant la migration de l'environnement de développement.

[Guides pratiques](docs/howto/README.md) · [Roadmap](ROADMAP.md) · [Changelog](CHANGELOG.md)

## Architecture

| Machine | Identifiant Ansible | Système | Fonction | État |
| --- | --- | --- | --- | --- |
| Aetherion v1 | Contrôleur Ansible | Ubuntu | Administration et hébergement local de l'environnement de développement. | Opérationnel, à migrer |
| Aetherion v2 | À confirmer dans l'inventaire | Ubuntu 26.04 ciblé pour la session sudo temporaire | Serveur physique dédié au développement et aux services internes. | En préparation |
| Aegis | `vps01` | Ubuntu 26.04 LTS | VPS destiné à l'hébergement des services publics. | Opérationnel |
| Nexus v2 | `nexus` | Raspberry Pi OS Lite 64 bits, Debian 13 | DNS local et passerelle WireGuard entre Aegis et le réseau LabSpace. | Opérationnel |

```mermaid
flowchart LR
    subgraph LAN["Réseau local LabSpace"]
        A["Aetherion v1<br/>Contrôleur Ansible"]
        A2["Aetherion v2<br/>Serveur dédié en préparation"]
        N["Nexus v2<br/>DNS / Passerelle WireGuard"]
        L["Clients du LAN"]

        L -->|DNS| N
        N -.->|Résolution des services locaux| A
        A -.->|Migration| A2
        A -->|SSH / Ansible| N
    end

    subgraph VPS["Aegis - VPS"]
        V["Socle système"]
        T["Traefik"]
        M["Page de maintenance"]
        E["ElpisDD - à déployer"]
        P["PostgreSQL 18"]
        B["Sauvegardes locales"]

        V --- T
        T --> M
        T -.-> E
        E -.-> P
        V --- P
        P --> B
    end

    A -->|SSH / Ansible| V
    N <-->|WireGuard| V

    I["Internet"] --> C["Cloudflare"]
    C -->|HTTPS / mTLS| T
    B -->|Signaux de sauvegarde| H["Healthchecks.io"]
```

Les services publics passent par Cloudflare et Traefik. PostgreSQL est isolé sur un réseau Docker interne dédié et ne publie aucun port sur l'hôte.

Nexus assure la résolution des noms internes et maintient le tunnel WireGuard vers Aegis. Le routage vers les services du LAN est limité aux flux explicitement autorisés.

Aetherion héberge actuellement l'environnement de développement. Sa migration vers un serveur physique dédié permettra de réduire la dépendance au poste de travail principal.

## Principes de conception

- **Reproductibilité** : centraliser les paramètres dans les rôles, les templates et les inventaires.
- **Idempotence** : appliquer uniquement les changements nécessaires.
- **Sécurité** : limiter les accès, les privilèges et les ports exposés.
- **Modularité** : permettre le déploiement et la maintenance d'un rôle indépendamment des autres.
- **Portabilité** : adapter les configurations aux systèmes, architectures et fonctions des machines.
- **Validation** : simuler les modifications, contrôler l'état réel et vérifier la persistance après redémarrage.
- **Séparation des secrets** : conserver les données sensibles hors du dépôt Git et utiliser Ansible Vault.
- **Pragmatisme** : adapter le niveau de durcissement et de complexité aux besoins réels de chaque équipement.

## Groupes d'inventaire

Les groupes définissent le périmètre des différents playbooks.

| Groupe | Fonction |
| --- | --- |
| `vps` | Serveurs destinés à l'hébergement des services publics. |
| `lan` | Serveurs et équipements du réseau local. |
| `wireguard` | Hôtes participant au réseau privé WireGuard. |

Un même hôte peut appartenir à plusieurs groupes. Par exemple, Nexus appartient aux groupes `lan` et `wireguard`, tandis qu'Aegis appartient aux groupes `vps` et `wireguard`.

Le playbook `configure.yml` contient actuellement deux blocs distincts pour les groupes `vps` et `lan`.

Sans limitation explicite, les deux groupes sont concernés par son exécution. Utiliser `--limit` pour cibler uniquement les machines souhaitées.

## État des rôles

### Socle système et réseau

| Rôle | Mission | État |
| --- | --- | --- |
| [common](roles/common/) | Configuration et prérequis communs du système. | ✅ Validé V1 |
| [users](roles/users/) | Utilisateurs, groupes et privilèges. | ✅ Validé V1 |
| [ssh](roles/ssh/) | Sécurisation d'OpenSSH et accès par clé. | ✅ Validé V1 |
| [sudo](roles/sudo/) | Installation et activation facultatives de PAM-RSSH pour sudo. | 🧪 Essai sur Aetherion v2 |
| [pre-ansible-sudo](docs/howto/session-sudo-ansible.md) | Préparation et ouverture facultatives d'une session sudo temporaire. | 🧪 Validation de la chaîne à compléter |
| [firewall](roles/firewall/) | Politique UFW, filtrage IPv4/IPv6 et flux routés. | ✅ Validé V1 |
| [hardening](roles/hardening/) | AppArmor et durcissement des paramètres du noyau. | ✅ Validé V1 sur Aegis |
| [updates](roles/updates/) | Maintenance APT, mises à jour automatiques, Ubuntu Pro et Livepatch. | ✅ Validé V1 sur Aegis |
| [logging](roles/logging/) | Journal système persistant et limites de stockage avec journald. | ✅ Validé V1 sur Nexus |
| [dns](roles/dns/) | DNS du LAN avec dnsmasq et gestion facultative du résolveur NetworkManager. | ✅ Validé V1 sur Nexus |
| [wireguard](roles/wireguard/) | Tunnel privé entre Aegis et Nexus et gestion du routage nécessaire. | ✅ Validé V1 |
| [docker](roles/docker/) | Installation, configuration, sécurisation réseau et validation de Docker. | ✅ Validé V1 sur Aegis |
| `bootstrap` | Initialisation automatisée d'une installation vierge. | ⏳ À finaliser |
| `audit` | Audit système, réseau, sécurité et conformité. | ⏳ À développer |

### Services applicatifs

| Rôle | Mission | État |
| --- | --- | --- |
| [traefik](roles/traefik/) | Reverse proxy, ACME DNS-01, certificats wildcard et authentification mutuelle TLS. | ✅ Validé V1 |
| [postgresql](roles/postgresql/) | PostgreSQL 18, réseau interne, sauvegardes, restauration isolée et suivi des tâches. | ✅ Service validé V1 ; rétention en simulation |

La mention « Validé V1 » signifie que le rôle a été éprouvé sur au moins un équipement correspondant à son périmètre d'utilisation.

Elle ne constitue pas encore une validation de reconstruction complète, une garantie de compatibilité avec toutes les distributions Linux ou un audit de sécurité exhaustif.

## Organisation du dépôt

```text
LabSpace-Ansible/
├── README.md
├── ROADMAP.md
├── CHANGELOG.md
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
│   ├── pre-ansible-sudo.yml
│   ├── configure.yml
│   ├── wireguard.yml
│   ├── wireguard-return.yml
│   ├── traefik.yml
│   ├── maintenance.yml
│   └── postgresql.yml
├── services/
│   └── maintenance/
└── roles/
    ├── common/
    ├── users/
    ├── sudo/
    ├── pre-ansible-sudo/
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

### Inventaires privés et Git worktrees

Les inventaires réels, leurs variables et les secrets sont exclus du suivi Git.

Lors de l'utilisation de Git worktrees, chaque branche possède son propre répertoire de travail. Les fichiers privés non versionnés ne sont pas automatiquement reproduits dans les nouveaux worktrees.

Il est recommandé de conserver une source d'inventaire privée indépendante des branches Git, afin d'éviter la duplication des secrets et les divergences de configuration.

Ansible permet de sélectionner un inventaire externe à l'aide de l'option `-i` ou de la variable d'environnement `ANSIBLE_INVENTORY`.

Conserve `host_vars` et `group_vars` à côté de l'inventaire effectivement sélectionné. Le [guide d'inventaire](docs/howto/inventaire.md#gestion-des-inventaires-privés-avec-git-worktrees) détaille les méthodes de sélection.

Avant chaque intervention, vérifier l'inventaire effectivement chargé :

```bash
ansible-inventory --graph
```

## Démarrage rapide

Les commandes suivantes sont à exécuter depuis la racine du dépôt sur le contrôleur Ansible.

### 1. Préparer l'environnement

Installer Ansible et les collections nécessaires :

```bash
ansible-galaxy collection install -r requirements.yml
```

Pour WireGuard, installer également la collection `ansible.posix` dans la version prévue par le projet :

```bash
ansible-galaxy collection install ansible.posix:2.2.2
```

Le fichier `requirements-git.yml` constitue une alternative permettant d'installer les collections depuis leurs dépôts Git lorsque Galaxy est indisponible.

```bash
ansible-galaxy collection install -r requirements-git.yml
```

Préparer ensuite :

- L'inventaire de production existant ou, si tu pars de zéro, un inventaire construit à partir de `inventories/production/hosts.example.yml`.
- Les groupes nécessaires aux machines administrées.
- Les variables privées de chaque hôte.
- Les clés SSH et l'accès au Vault.
- L'accès administrateur aux machines cibles.

Consulter les guides [Inventaire](docs/howto/inventaire.md) et [Première exécution](docs/howto/premiere-execution.md) avant de poursuivre.

### 2. Vérifier la connexion

```bash
ansible-inventory --graph

ansible-playbook playbooks/preflight.yml --limit vps01
ansible-playbook playbooks/preflight.yml --limit nexus
```

Le playbook `preflight.yml` vérifie :

- La connexion SSH.
- Le fonctionnement de Python sur la cible.
- L'élévation des privilèges.
- Les principales informations système.

Si nécessaire, ajouter `--ask-vault-pass` ou `--ask-become-pass` selon la configuration de l'environnement.

### 3. Simuler la configuration

Vérifier la syntaxe et les hôtes ciblés :

```bash
ansible-playbook playbooks/configure.yml --syntax-check

ansible-playbook playbooks/configure.yml \
    --limit vps01 --list-hosts

ansible-playbook playbooks/configure.yml \
    --limit nexus --list-hosts
```

Simuler ensuite les configurations :

```bash
ansible-playbook playbooks/configure.yml \
    --limit vps01 --check

ansible-playbook playbooks/configure.yml \
    --limit nexus --check
```

Le mode check simule les changements lorsque les modules le permettent. Certaines validations de l'état réel sont volontairement ignorées en simulation.

L'option `--diff` permet d'examiner les modifications des fichiers. Utiliser cette option uniquement lorsque les différences peuvent être affichées sans exposer de données sensibles.

### 4. Appliquer la configuration

```bash
ansible-playbook playbooks/configure.yml --limit vps01
ansible-playbook playbooks/configure.yml --limit nexus
```

Pour isoler un rôle, utiliser ses tags :

```bash
ansible-playbook playbooks/configure.yml \
    --limit vps01 --tags docker --check

ansible-playbook playbooks/configure.yml \
    --limit vps01 --tags docker
```

```bash
ansible-playbook playbooks/configure.yml \
    --limit nexus --tags dns,logging --check

ansible-playbook playbooks/configure.yml \
    --limit nexus --tags dns,logging
```

Les tags sélectionnent les tâches. Ils ne remplacent pas les conditions d'activation définies dans les rôles et les variables d'inventaire.

### 5. Déployer le réseau privé

```bash
ansible-playbook playbooks/wireguard.yml --list-hosts
ansible-playbook playbooks/wireguard.yml --check
ansible-playbook playbooks/wireguard.yml
```

Le playbook WireGuard nécessite la préparation préalable des variables, des règles de pare-feu et des clés de chaque pair.

Il applique le rôle `firewall` avant le rôle `wireguard`.

La route de retour vers Aegis depuis Aetherion est gérée séparément par `wireguard-return.yml`.

Ce dernier s'exécute localement sur la machine de contrôle. Vérifier le nom de l'hôte, l'interface et les paramètres réseau avant son utilisation, notamment lors de la migration vers Aetherion v2.

### 6. Déployer le reverse proxy et PostgreSQL

Après validation du socle Docker et préparation des variables privées :

```bash
ansible-playbook playbooks/traefik.yml \
    --limit vps01 --check

ansible-playbook playbooks/traefik.yml \
    --limit vps01

ansible-playbook playbooks/postgresql.yml \
    --limit vps01 --check

ansible-playbook playbooks/postgresql.yml \
    --limit vps01
```

Traefik requiert les paramètres Cloudflare, ACME et les autorités de certification AOP selon la politique retenue.

PostgreSQL utilise une image personnalisée publiée sur GHCR, épinglée par digest. Le jeton de lecture est requis pour son téléchargement lorsqu'elle est absente.

Les secrets sont préparés via Ansible Vault.

## Nexus v2

Nexus repose sur un Raspberry Pi 5 équipé de Raspberry Pi OS Lite 64 bits, basé sur Debian 13.

Son rôle principal est de fournir les services réseau nécessaires au fonctionnement du LAN LabSpace, indépendamment de la disponibilité du poste de développement.

### Fonctionnalités

- Adresse IPv4 statique sur l'interface Ethernet.
- Interface Wi-Fi désactivée.
- Résolution DNS locale avec dnsmasq.
- Transmission des requêtes externes vers des serveurs DNS amont.
- Gestion du résolveur système via NetworkManager.
- Tunnel WireGuard vers Aegis.
- Transfert IPv4 et filtrage des flux routés via UFW.
- Administration SSH par clé.
- Journalisation persistante avec limites adaptées au stockage de l'équipement.

### Périmètre Ansible

Les validations sur Nexus couvrent notamment les comptes, SSH, la journalisation et le DNS dans le bloc LAN. Le playbook `wireguard.yml` prépare le pare-feu pour le tunnel et configure WireGuard. L'adresse statique et la désactivation du Wi-Fi relèvent de la préparation manuelle du système.

### Contrôles fonctionnels

Depuis Nexus :

```bash
ip -br address
ip route

sudo wg show wg0
sysctl net.ipv4.ip_forward

sudo ufw status numbered

systemctl is-active dnsmasq
cat /etc/resolv.conf
getent ahostsv4 example.org

sudo systemctl is-active systemd-journald
sudo journalctl --disk-usage
```

Pour vérifier la configuration effective de journald :

```bash
systemd-analyze cat-config systemd/journald.conf
```

Consulter les guides :

- [Configurer le DNS de Nexus](docs/howto/nexus-dns.md)
- [Configurer la journalisation persistante](docs/howto/nexus-journald.md)
- [Configurer le réseau privé WireGuard](docs/howto/wireguard.md)

## Aetherion v2

Le bloc `lan` de `configure.yml` appelle les rôles dans l'ordre suivant. La session d'administration est prévalidée avant la collecte des faits quand `ansible_become_exe` vaut `/usr/bin/sudo.ws`.

| Ordre | Rôle | Condition de gestion |
| --- | --- | --- |
| 1–2 | `common`, `users` | Paramètres propres à chaque rôle. |
| 3 | `sudo` | Installation de PAM-RSSH avec `sudo_pam_rssh_enabled`, activation PAM avec `sudo_pam_rssh_activate` en complément. |
| 4 | `ssh` | Paramètres du rôle SSH. |
| 5 | `firewall` | `firewall_manage: true`. |
| 6 | `hardening` | `hardening_enabled: true`. |
| 7 | `updates` | Ubuntu avec `updates_manage: true`. Les paquets par défaut incluent le client Ubuntu Pro. |
| 8–9 | `logging`, `dns` | Paramètres propres à chaque rôle. |
| 10 | `docker` | `docker_manage: true` et dépôt APT adapté à la cible. |

La [procédure de session sudo Ansible](docs/howto/session-sudo-ansible.md) décrit les prérequis, l'ouverture et l'expiration. Les paramètres de ces rôles se règlent pour l'alias concerné dans l'inventaire sélectionné.

## Sécurité et maintenance

### Aegis

Le socle et les services actuellement déployés sur Aegis comprennent :

- OpenSSH sécurisé, règles UFW et durcissement AppArmor/sysctl.
- Mises à jour automatiques et services Ubuntu Pro configurés selon l'inventaire.
- Tunnel WireGuard vers Nexus.
- Docker Engine issu du dépôt officiel, avec rotation des journaux, Live Restore et restriction des privilèges par défaut.
- Publication des ports Docker limitée à localhost par défaut et filtrage personnalisé des flux entrants vers les bridges Docker standards en IPv4 et IPv6.
- Traefik avec socket-proxy Docker à accès restreint, découverte explicite des services, DNS-01 Cloudflare et certificats Let's Encrypt couvrant les deux zones et leurs sous-domaines de premier niveau.
- HTTPS seul à l'origine publique, accès TCP/443 limité aux plages Cloudflare autorisées, TLS 1.3, SNI strict et politiques AOP personnalisées par zone.
- Redirection HTTP vers HTTPS gérée en périphérie par Cloudflare.
- Adresses clientes transmises via les en-têtes des proxys de confiance.
- PostgreSQL 18 sur `labspace-db`, sans publication de 5432, authentification SCRAM pour les connexions applicatives et administration locale via peer.
- Fichiers de configuration sous `/etc/labspace/compose/`, données PostgreSQL persistantes et secrets protégés.
- Unités systemd pour le cycle de vie des services.

**La publication d'un service public doit être volontaire et documentée.**

Le filtrage Docker ne remplace pas UFW pour les services de l'hôte et ne couvre pas à lui seul tous les modes réseau des conteneurs.

### Gestion des secrets

Les éléments suivants ne doivent pas être ajoutés au dépôt Git :

- Inventaires réels et variables privées.
- Clés privées SSH et WireGuard.
- Mots de passe et jetons d'API.
- Secrets applicatifs.
- Mots de passe Ansible Vault.
- Identifiants des registres de conteneurs.
- Archives contenant des données sensibles.

Les variables sensibles sont conservées dans Ansible Vault et les fichiers privés exclus du suivi Git.

Les clés publiques peuvent être déclarées dans les variables des comptes administrés. Les clés d'automatisation doivent rester distinctes des clés utilisées pour l'administration interactive.

Les données nécessaires à une restauration doivent être sauvegardées séparément et protégées.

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

Les scripts de sauvegarde et de rétention utilisent un verrou exclusif.

Le script de restauration utilise désormais un verrou partagé sur le même fichier afin d'empêcher la suppression des archives pendant une restauration.

La validation fonctionnelle de cette protection reste à effectuer.

### Commandes d'exploitation depuis Aetherion

```bash
# Exécuter une sauvegarde.
ansible vps01 -b -m ansible.builtin.command \
    -a "systemctl start labspace-postgresql-backup.service"

# Consulter le résultat.
ansible vps01 -b -m ansible.builtin.command \
    -a "journalctl -u labspace-postgresql-backup.service -n 50 --no-pager"

# Consulter la prochaine exécution.
ansible vps01 -b -m ansible.builtin.command \
    -a "systemctl list-timers --all labspace-postgresql-backup.timer"

# Simuler la rétention sans supprimer de sauvegarde.
ansible vps01 -b -m ansible.builtin.command \
    -a "/usr/local/sbin/labspace-postgresql-backup-retention --dry-run"
```

Pour tester une restauration, exécuter `/usr/local/sbin/labspace-postgresql-restore-test` avec le chemin absolu d'une sauvegarde publiée.

Un test avec la base témoin `labspace_backup_probe` a récupéré la valeur `1|LabSpace-restore-ok` puis supprimé le conteneur temporaire et son volume. Ce test ne modifie pas la base de production.

La sonde Healthchecks a reçu les signaux `start` et `success` lors d'une exécution manuelle du service. Le secret de la sonde est protégé par Ansible Vault ; les erreurs de transmission n'interrompent pas la sauvegarde.

La réception effective d'une alerte d'échec et le déclenchement nocturne du timer restent à vérifier.

**Limites actuelles :** les sauvegardes sont locales au VPS, sans copie externalisée ni récupération à un instant précis (PITR).

La suppression réelle ne doit pas être activée avant validation du verrou partagé et du traitement d'une archive expirée dans un environnement isolé.

## Processus de validation

Chaque évolution suit la même démarche :

1. Vérification des prérequis et de l'inventaire.
2. Contrôle de syntaxe et sélection des hôtes.
3. Simulation des modifications.
4. Application réelle de la configuration.
5. Contrôles fonctionnels et de sécurité via Ansible.
6. Nouvelle exécution pour vérifier l'idempotence.
7. Contrôle de persistance après redémarrage lorsque nécessaire.
8. Mise à jour de la documentation et du changelog.

Un déploiement déjà conforme doit normalement produire :

```text
changed=0
unreachable=0
failed=0
```

Des opérations de maintenance, comme le rafraîchissement du cache APT, peuvent toutefois produire un changement légitime.

### Validations d'Aegis

Dernière validation Docker :

```text
vps01 : ok=36 changed=0 unreachable=0 failed=0 skipped=1
```

Le filtrage a été testé en conditions réelles en IPv4 et IPv6, puis contrôlé après rechargement d'UFW et redémarrage complet du VPS.

WireGuard est également opérationnel après redémarrage d'Aegis.

Validations du 29 décembre 2026 :

| Périmètre | Résultat |
| --- | --- |
| Traefik | `ok=35 changed=0 unreachable=0 failed=0 skipped=1` |
| PostgreSQL après reboot, avant ajout des sauvegardes | `ok=31 changed=0 unreachable=0 failed=0 skipped=23` |
| Sauvegarde planifiée, avant ajout de la supervision et de la rétention | `ok=36 changed=0 unreachable=0 failed=0 skipped=23` |
| Déploiement de la rétention en mode simulation | `ok=41 changed=3 unreachable=0 failed=0 skipped=23` |

Le redémarrage d'Aegis a conservé le même identifiant de cluster PostgreSQL ainsi que les services attendus.

Les sondes HTTPS des deux zones répondent, les connexions directes sans certificat client ou avec un certificat non approuvé ont été rejetées, et la page de maintenance est accessible.

La dernière extension du rôle PostgreSQL doit encore être rejouée pour confirmer son idempotence globale.

### Validations de Nexus v2

Les contrôles suivants ont été effectués lors de la migration vers le Raspberry Pi 5 :

- Connexion Ansible et élévation des privilèges.
- Configuration des paquets essentiels.
- Résolution DNS interne et externe.
- Communication bidirectionnelle avec Aegis via WireGuard.
- Activation du transfert IPv4.
- Vérification des règles UFW associées aux flux nécessaires.
- Configuration effective du journal persistant.
- Vérification de l'espace occupé par journald.
- Idempotence des rôles testés.

Résultats significatifs :

| Périmètre | Résultat |
| --- | --- |
| Prévalidation | `ok=4 changed=0 unreachable=0 failed=0` |
| Rôle common | `ok=3 changed=0 unreachable=0 failed=0 skipped=11` |
| DNS | `ok=6 changed=0 unreachable=0 failed=0` |
| WireGuard et pare-feu | `ok=22 changed=0 unreachable=0 failed=0 skipped=3` |
| Journalisation | `ok=7 changed=0 unreachable=0 failed=0` |

Le chantier Nexus v2 est considéré comme fonctionnel pour les besoins actuels de LabSpace.

La validation complète de reconstruction et le contrôle global de persistance après redémarrage restent des étapes distinctes.

## Roadmap

### Jalons réalisés

- [x] Fondation Ansible et inventaire.
- [x] Configuration et sécurisation du système Aegis.
- [x] Mises à jour et maintenance d'Aegis.
- [x] Réseau privé WireGuard.
- [x] Installation et sécurisation de Docker sur Aegis.
- [x] Traefik, Cloudflare, certificats wildcard et AOP personnalisé.
- [x] Page de maintenance publique.
- [x] PostgreSQL 18 isolé et démarrage automatique.
- [x] Sauvegarde logique et restauration réelle en isolation.
- [x] Supervision externe des sauvegardes avec Healthchecks.io.
- [x] Migration de Nexus vers un Raspberry Pi 5.
- [x] Intégration de Nexus dans le groupe LAN.
- [x] DNS local et gestion du résolveur NetworkManager.
- [x] Journalisation persistante sur Nexus.
- [x] Validation fonctionnelle et fusion du chantier Nexus dans `main`.

### Priorités opérationnelles

1. **Préparer Aetherion v2.**
2. Étendre LabSpace Ansible aux besoins du serveur de développement.
3. Migrer les services, les données et le contrôleur Ansible depuis Aetherion v1.
4. Valider le nouvel environnement avant la mise hors service d'Aetherion v1.
5. Reprendre et finaliser les travaux restants sur Aegis.
6. Reprendre le développement et préparer le déploiement public d'ElpisDD.

### Travaux techniques à poursuivre

- [ ] Valider le verrou partagé PostgreSQL.
- [ ] Tester la suppression des sauvegardes expirées en isolation.
- [ ] Activer la rétention PostgreSQL après validation.
- [ ] Confirmer l'idempotence globale du rôle PostgreSQL.
- [ ] Vérifier la réception des alertes de sauvegarde.
- [ ] Mettre en place les sondes HTTP externes Upptime.
- [ ] Externaliser les sauvegardes chiffrées vers le bucket.
- [ ] Prévoir une copie indépendante des sauvegardes sur Aetherion v2.
- [ ] Finaliser le rôle `bootstrap`.
- [ ] Développer le rôle `audit`.
- [ ] Mettre en place une supervision IPv4/IPv6 indépendante.
- [ ] Tester la reconstruction complète d'un serveur vierge.
- [ ] Valider les procédures de restauration applicative.

> **Point de vigilance :** la connectivité IPv6 publique d'Aegis a présenté des interruptions intermittentes lors des tests. La connectivité a été rétablie, mais sa stabilité reste à surveiller.

Consulter la [roadmap détaillée](ROADMAP.md) pour suivre les phases du projet et leurs critères de validation.

## Documentation

### Administration Ansible

- [Guides pratiques](docs/howto/README.md)
- [Gestion de l'inventaire](docs/howto/inventaire.md)
- [Première exécution](docs/howto/premiere-execution.md)
- [Organisation et utilisation des rôles](docs/howto/roles.md)

### Système et réseau

- [Mises à jour et Ubuntu Pro](docs/howto/updates.md)
- [Configuration WireGuard](docs/howto/wireguard.md)
- [Configuration DNS de Nexus](docs/howto/nexus-dns.md)
- [Journalisation persistante de Nexus](docs/howto/nexus-journald.md)

### Services et conteneurs

- [Installation et sécurisation de Docker](docs/howto/docker.md)
- [Déploiement de Traefik](docs/howto/traefik.md)
- [Page de maintenance](docs/howto/maintenance.md)
- [Déploiement de PostgreSQL 18](docs/howto/postgresql.md)
- [Sauvegardes PostgreSQL et test de restauration](docs/howto/postgresql-sauvegardes.md)

### Suivi du projet

- [Roadmap](ROADMAP.md)
- [Changelog](CHANGELOG.md)

## Reconstruction et restauration

L'objectif final est de pouvoir réinstaller une machine, retrouver son accès administrateur, puis reconstruire automatiquement son socle système, réseau et applicatif selon sa fonction dans l'infrastructure.

La procédure doit tenir compte des différences entre les serveurs publics, les serveurs internes et les équipements réseau.

Ansible ne remplace pas une stratégie de sauvegarde : les inventaires privés, les secrets Vault, les clés, les données applicatives, les bases de données et les volumes doivent faire l'objet d'une procédure de sauvegarde et de restauration distincte.

La restauration logique PostgreSQL a été validée sur une instance isolée et des données témoins.

La restauration d'ElpisDD, la conservation externalisée des sauvegardes et la reconstruction intégrale sur une installation vierge restent à éprouver avant de considérer le plan de reprise d'activité comme validé.
