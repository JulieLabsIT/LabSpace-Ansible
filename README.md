# LabSpace Ansible

**Automatisation, sécurisation et reconstruction de l'infrastructure LabSpace.**

LabSpace Ansible centralise la configuration des serveurs et équipements de LabSpace à l'aide d'Ansible. Son objectif est de transformer une installation Ubuntu vierge en un environnement sécurisé, opérationnel et reproductible, avec un minimum d'interventions manuelles.

> **État du projet — 28 décembre 2026 :** 8 rôles sur 10 sont validés en V1 sur l'infrastructure existante. La reconstruction intégrale d'un VPS vierge reste à éprouver.

📖 [Accéder aux guides pratiques](docs/howto/README.md)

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
```

Le déploiement des applications, notamment ElpisDD, constitue une étape distincte de la préparation du socle système et réseau.

## Principes de conception

- **Reproductibilité** : centraliser les paramètres dans les rôles, les templates et les inventaires.
- **Idempotence** : appliquer uniquement les changements nécessaires.
- **Sécurité** : limiter les accès, les privilèges et les ports exposés.
- **Modularité** : permettre le déploiement et la maintenance d'un rôle indépendamment des autres.
- **Validation** : simuler les modifications, contrôler l'état réel et vérifier la persistance après redémarrage.
- **Séparation des secrets** : conserver les données sensibles hors du dépôt Git et utiliser Ansible Vault.

## État des rôles

| Rôle | Mission | État |
| --- | --- | --- |
| [common](roles/common/) | Configuration et prérequis communs du système. | ✅ Validé V1 |
| [users](roles/users/) | Utilisateurs, groupes et privilèges. | ✅ Validé V1 |
| [ssh](roles/ssh/) | Sécurisation d'OpenSSH et accès par clé. | ✅ Validé V1 |
| [firewall](roles/firewall/) | Politique UFW, filtrage IPv4/IPv6 et flux routés. | ✅ Validé V1 |
| [hardening](roles/hardening/) | AppArmor et durcissement des paramètres du noyau. | ✅ Validé V1 |
| [updates](roles/updates/) | Maintenance APT, mises à jour automatiques, Ubuntu Pro et Livepatch. | ✅ Validé V1 |
| [wireguard](roles/wireguard/) | Tunnel privé entre Aegis et Nexus et gestion du routage nécessaire. | ✅ Validé V1 |
| [docker](roles/docker/) | Installation, configuration, sécurisation réseau et validation de Docker. | ✅ Validé V1 |
| `bootstrap` | Initialisation automatisée d'un VPS vierge. | ⏳ À finaliser |
| `audit` | Audit système, réseau, sécurité et conformité. | ⏳ À développer |

La mention « Validé V1 » signifie que le rôle a été éprouvé sur l'infrastructure existante. Elle ne constitue pas encore une validation de reconstruction complète ni un audit de sécurité exhaustif.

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
│   ├── wireguard-return.yml
│   ├── traefik.yml
│   ├── maintenance.yml
│   └── postgresql.yml
└── roles/
    ├── common/
    ├── users/
    ├── ssh/
    ├── firewall/
    ├── hardening/
    ├── updates/
    ├── wireguard/
    ├── docker/
    ├── traefik/
    └── postgresql/
```

## Démarrage rapide

Les commandes suivantes sont à exécuter depuis la racine du dépôt sur le contrôleur Ansible.

### 1. Préparer l'environnement

- Installer Ansible et les dépendances déclarées dans les fichiers de requirements du projet.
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

## Sécurité et maintenance

Le socle actuellement déployé sur Aegis comprend :

- OpenSSH sécurisé, règles UFW et durcissement AppArmor/sysctl.
- Mises à jour automatiques et services Ubuntu Pro configurés selon l'inventaire.
- Tunnel WireGuard vers Nexus.
- Docker Engine issu du dépôt officiel, avec rotation des journaux, Live Restore et restriction des privilèges par défaut.
- Publication des ports Docker limitée à localhost par défaut et filtrage personnalisé des flux entrants vers les bridges Docker standards en IPv4 et IPv6.

**La publication d'un service public doit être volontaire et documentée.** Le filtrage Docker ne remplace pas UFW pour les services de l'hôte et ne couvre pas à lui seul tous les modes réseau des conteneurs.

Les secrets, clés privées, jetons, mots de passe et inventaires réels ne doivent pas être ajoutés au dépôt, même lorsqu'il est privé. Les données nécessaires à une restauration doivent être sauvegardées séparément et protégées.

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

## Roadmap

- [x] Fondation Ansible et inventaire.
- [x] Configuration et sécurisation du système.
- [x] Mises à jour et maintenance.
- [x] Réseau privé WireGuard.
- [x] Installation et sécurisation de Docker.
- [ ] Déploiement de Traefik et des services publics.
- [ ] Migration progressive d'ElpisDD.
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

La procédure de reconstruction intégrale sera validée sur une installation vierge avant d'être considérée comme prête pour une restauration de production.
