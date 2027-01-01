# Gérer les inventaires et les secrets

L'inventaire Ansible décrit les machines administrées par LabSpace, leurs paramètres de connexion, leurs groupes et leurs variables de configuration.

Il permet de séparer la configuration générique des rôles des particularités propres à chaque équipement.

Les inventaires réels et leurs variables privées ne doivent pas être versionnés dans Git. Sauf indication contraire, exécute les commandes sur le contrôleur Ansible, depuis la racine du worktree.

## Organisation des inventaires

Tu peux séparer les inventaires par environnement selon les fichiers dont tu disposes.

| Environnement | Utilisation |
| --- | --- |
| `production` | Infrastructure LabSpace opérationnelle. |
| `staging` | Environnement de test et de validation. |

Par défaut, le fichier [ansible.cfg](../../ansible.cfg) utilise l'inventaire de production :

```ini
[defaults]
inventory = ./inventories/production/hosts.yml
```

L'organisation standard d'un inventaire est la suivante :

```text
inventories/
├── production/
│   ├── hosts.example.yml
│   ├── hosts.yml
│   ├── group_vars/
│   └── host_vars/
└── staging/
    ├── hosts.yml
    ├── group_vars/
    └── host_vars/
```

Le fichier `hosts.example.yml` constitue un modèle versionné.

Les fichiers `hosts.yml`, `group_vars/` et `host_vars/` contiennent les configurations réelles et sont exclus du suivi Git.

## Déclarer une cible

Si tu disposes déjà d'une source privée, [sélectionne cet inventaire](#méthode-1--sélectionner-explicitement-linventaire). Sur un nouveau clone sans inventaire existant, tu peux initialiser un inventaire local sans écraser de fichier.

Depuis la racine du dépôt :

```bash
cd inventories/production

cp -n hosts.example.yml hosts.yml
mkdir -p host_vars group_vars

cd ../..
```

Dans la suite du guide, `hosts.yml` désigne le fichier d'inventaire sélectionné. Sauf mention contraire, les chemins `host_vars/` et `group_vars/` sont relatifs au dossier contenant ce fichier. Ainsi, les modifications et les commandes Ansible portent sur la même source.

Voici un exemple complet utilisant des adresses fictives :

```yaml
---
all:
  children:

    vps:
      hosts:
        vps01:
          ansible_host: 192.0.2.10
          ansible_user: admin
          ansible_port: 22
          ansible_python_interpreter: /usr/bin/python3

    lan:
      hosts:
        nexus:
          ansible_host: 192.0.2.3
          ansible_user: admin
          ansible_port: 22
          ansible_python_interpreter: /usr/bin/python3

    wireguard:
      hosts:
        vps01: {}
        nexus: {}
```

Remplace les adresses et comptes d'exemple par ceux des équipements réels.

Ne conserve pas de machines fictives dans un inventaire destiné à être utilisé en production.

### Groupes d'inventaire

| Groupe | Fonction |
| --- | --- |
| `all` | Ensemble des hôtes de l'inventaire. |
| `vps` | Serveurs destinés à l'hébergement des services publics. |
| `lan` | Serveurs et équipements du réseau local. |
| `wireguard` | Hôtes participant au réseau privé WireGuard. |

Un même hôte peut appartenir à plusieurs groupes.

Dans l'exemple précédent, `vps01` est déclaré dans le groupe `vps`, puis référencé dans `wireguard` sans redéfinir ses paramètres de connexion.

Nexus appartient quant à lui aux groupes `lan` et `wireguard`.

Cette organisation évite la duplication des paramètres de connexion.

### Ajouter un VPS

Pour ajouter un nouveau VPS, complète le groupe `vps` :

```yaml
vps:
  hosts:
    vps01:
      ansible_host: 192.0.2.10
      ansible_user: admin

    vps02:
      ansible_host: 192.0.2.20
      ansible_user: admin
      ansible_port: 22
      ansible_python_interpreter: /usr/bin/python3
```

L'alias `vps02` relie l'inventaire au fichier suivant :

```text
host_vars/vps02.yml
```

Le nom système de la machine peut être différent de son alias Ansible.

### Ajouter un serveur LAN

Pour ajouter un serveur interne, complète le groupe `lan` :

```yaml
lan:
  hosts:
    nexus:
      ansible_host: 192.0.2.3
      ansible_user: admin

    lan01:
      ansible_host: 192.0.2.30
      ansible_user: admin
      ansible_port: 22
      ansible_python_interpreter: /usr/bin/python3
```

Créer ensuite le fichier de variables associé :

```text
host_vars/lan01.yml
```

L'appartenance au groupe `lan` permet de cibler cet hôte avec le bloc LAN de `configure.yml`.

Elle n'implique pas que tous les rôles disponibles dans le projet soient appliqués à cette machine.

## Choisir où définir une variable

Les valeurs génériques du projet sont définies dans les fichiers :

```text
roles/<rôle>/defaults/main.yml
```

Les variables d'inventaire permettent de personnaliser ces valeurs selon les groupes et les machines.

| Emplacement | Périmètre |
| --- | --- |
| `roles/<rôle>/defaults/main.yml` | Valeurs par défaut du rôle. |
| `group_vars/all.yml` | Variables communes à tous les hôtes. |
| `group_vars/vps.yml` | Variables communes aux VPS. |
| `group_vars/lan.yml` | Variables communes aux équipements LAN. |
| `group_vars/wireguard.yml` | Variables communes aux pairs WireGuard. |
| `host_vars/vps01.yml` | Configuration spécifique à `vps01`. |
| `host_vars/nexus.yml` | Configuration spécifique à Nexus. |

Pour les paramètres de l'infrastructure, privilégie les valeurs communes dans `group_vars` et les exceptions dans `host_vars`. Les exemples utilisent les noms d'alias de l'inventaire, indépendamment du nom système.

### Exemple de variables communes

Dans `group_vars/all.yml` :

```yaml
---
common_timezone: Europe/Paris
```

Dans `group_vars/lan.yml` :

```yaml
---
common_chrony_enabled: true
```

Dans `host_vars/nexus.yml` :

```yaml
---
common_hostname: nexus

dns_manage: true
logging_manage: true
```

Les variables d'un hôte permettent de surcharger les valeurs communes définies dans ses groupes. Pour utiliser cet exemple sur Nexus, complète d'abord [les paramètres requis du rôle DNS](nexus-dns.md#1-préparer-linventaire) et vérifie [la politique de journalisation](nexus-journald.md).

Un hôte peut cependant appartenir à plusieurs groupes. Éviter de définir des valeurs contradictoires pour une même variable dans plusieurs groupes de même niveau.

### Listes et dictionnaires

Une liste telle que `common_packages` remplace la liste précédente en entier.

Par exemple :

```yaml
common_packages:
  - curl
  - rsync
```

Cette déclaration ne se contente pas d'ajouter deux paquets à la liste par défaut du rôle.

Elle remplace cette liste.

Pour les paramètres du noyau, le rôle `hardening` prévoit explicitement une fusion via `hardening_sysctl_overrides`.

Consulter les fichiers de valeurs par défaut et les tâches des rôles avant de modifier une liste ou un dictionnaire.

### Activation des rôles

Certains rôles disposent d'une variable permettant d'activer leur gestion :

```yaml
dns_manage: true
logging_manage: true
docker_manage: true
firewall_manage: true
```

Ces variables doivent être définies uniquement lorsque les fonctionnalités correspondantes sont nécessaires sur la machine.

Le rôle doit également être présent dans le playbook exécuté.

Par exemple, définir `docker_manage: true` sur un hôte du groupe `lan` ne provoque pas l'installation de Docker tant que le rôle `docker` n'est pas inclus dans le playbook qui cible cet hôte.

Repasser une variable d'activation à `false` peut simplement arrêter la gestion par Ansible, sans annuler les modifications précédemment appliquées.

## Gestion des comptes et des clés SSH

Les comptes administrés sont déclarés dans la variable `users_accounts`.

Exemple dans `host_vars/vps02.yml` :

```yaml
---
common_hostname: web02
common_timezone: Europe/Paris

users_accounts:
  - name: admin
    shell: /bin/bash
    groups:
      - sudo
    ssh_keys:
      - "{{ lookup('ansible.builtin.file', '~/.ssh/id_ed25519_ansible.pub') }}"

ssh_allowed_users:
  - admin

ssh_hardening_enabled: false
firewall_manage: false
```

Le chemin de la clé publique doit exister sur le contrôleur Ansible.

La clé privée correspondante ne doit jamais être déclarée dans `users_accounts`.

Le compte de connexion doit déjà fonctionner avant le lancement du rôle.

### Clé d'automatisation Ansible

Une paire de clés dédiée permet de distinguer les accès automatisés des accès administratifs interactifs.

Pour charger la clé privée dans l'agent SSH :

```bash
ssh-add ~/.ssh/id_ed25519_ansible
```

Pour vérifier les clés actuellement chargées :

```bash
ssh-add -l
```

Il est également possible de préciser explicitement la clé à utiliser :

```bash
ansible nexus -m ansible.builtin.ping \
    --private-key ~/.ssh/id_ed25519_ansible
```

### Clés administratives supplémentaires

Plusieurs clés publiques peuvent être déclarées pour un même utilisateur.

```yaml
users_accounts:
  - name: admin
    shell: /bin/bash
    groups:
      - sudo
    ssh_keys:
      - "{{ lookup('ansible.builtin.file', '~/.ssh/id_ed25519_ansible.pub') }}"
      - "{{ lookup('ansible.builtin.file', '~/.ssh/id_labspace_yubikey.pub') }}"
      - "{{ lookup('ansible.builtin.file', '~/.ssh/id_labspace_recovery.pub') }}"
```

Cet exemple distingue :

- La clé d'automatisation Ansible.
- Une clé administrative associée à une YubiKey.
- Une éventuelle clé de secours.

Les noms de fichiers sont des exemples.

Lorsqu'une clé est générée sur un autre poste de travail, seule sa partie publique doit être transférée vers le contrôleur Ansible pour être déclarée dans l'inventaire.

La clé privée d'administration interactive doit rester protégée sur son environnement d'origine.

### Précautions avant le durcissement SSH

Avant d'activer `ssh_hardening_enabled` :

1. Vérifier la connexion avec le compte déclaré dans l'inventaire.
2. Vérifier que les clés publiques nécessaires sont installées.
3. Vérifier que le compte figure dans `ssh_allowed_users`.
4. Tester une nouvelle connexion SSH par clé.
5. Conserver une session administrative ouverte pendant l'intervention.
6. Prévoir un moyen d'accès de secours.

Les rôles `users` et `ssh` sont séparés afin de permettre l'installation des comptes et des clés avant le durcissement du service SSH.

## Fournir le mot de passe sudo

Si sudo demande un mot de passe et qu'aucune variable ne le fournit, ajouter `--ask-become-pass` à la commande du playbook.

```bash
ansible-playbook playbooks/preflight.yml \
    --limit nexus \
    --ask-become-pass
```

Pour automatiser l'élévation des privilèges, conserver le mot de passe sudo sous forme chiffrée avec Ansible Vault.

```bash
ansible-vault encrypt_string \
    --ask-vault-pass \
    --name ansible_become_password \
    --prompt
```

Saisir le mot de passe Vault puis la valeur sudo à chiffrer quand Ansible la demande.

Copier le bloc produit, depuis `ansible_become_password: !vault |`, dans le fichier de variables de l'hôte en conservant l'indentation.

Exemple de structure :

```yaml
---
common_hostname: nexus

ansible_become_password: !vault |
          $ANSIBLE_VAULT;1.1;AES256
          ...
```

Le bloc ci-dessus est uniquement illustratif et ne peut pas être utilisé comme secret valide.

Remplacer l'ancienne variable si elle existe.

Le mot de passe Vault doit rester hors du dépôt Git.

## Gestion des inventaires privés avec Git worktrees

Git worktree permet de travailler simultanément sur plusieurs branches d'un même dépôt.

Chaque worktree possède son propre répertoire de travail, mais les fichiers non versionnés ne sont pas automatiquement partagés.

Cela concerne notamment :

- Les inventaires réels.
- Les variables privées.
- Les secrets Ansible Vault.
- Les configurations locales ignorées par Git.

Dupliquer ces fichiers dans chaque worktree augmente les risques de divergence, d'oubli et de perte de configuration.

### Organisation recommandée

Conserver une source d'inventaire privée indépendante des répertoires Git.

L'organisation suivante constitue un exemple :

```text
exemple/
├── LabSpace-Ansible/              # Dépôt principal
├── inventaires-prives/
│   └── inventories/
│       ├── production/
│       │   ├── hosts.yml
│       │   ├── group_vars/
│       │   └── host_vars/
│       └── staging/
│           ├── hosts.yml
│           ├── group_vars/
│           └── host_vars/
└── worktrees/
    └── documentation/
```

Les répertoires Git contiennent les rôles, les templates, les playbooks et la documentation.

Le répertoire privé contient la configuration réelle des équipements.

Cette séparation permet aux différentes branches d'utiliser une source d'inventaire commune sans la versionner dans Git.

Dans les commandes ci-dessous, remplace `/chemin/vers/inventaires-prives` et, si nécessaire, les sous-répertoires par le chemin réel de ta source privée.

### Méthode 1 — Sélectionner explicitement l'inventaire

Ansible permet de sélectionner un inventaire externe avec l'option `-i`.

```bash
PRIVATE_INVENTORY="/chemin/vers/inventaires-prives/inventories/production/hosts.yml"
```

Avant de l'utiliser, vérifier que le fichier existe :

```bash
test -f "$PRIVATE_INVENTORY"
```

Si `test -f` réussit, affiche les groupes et les alias. Vérifie que le groupe et l'alias attendus sont présents avant de passer au contrôle de connexion.

```bash
ansible-inventory -i "$PRIVATE_INVENTORY" --graph
```

Pour vérifier la connexion et sudo, lance `preflight.yml` avec le même inventaire. Ajoute `--ask-vault-pass` ou `--ask-become-pass` selon la configuration de l'hôte. Cette commande contacte Nexus.

```bash
ansible-playbook \
    -i "$PRIVATE_INVENTORY" \
    playbooks/preflight.yml \
    --limit nexus
```

Ansible charge les variables `host_vars` et `group_vars` associées au répertoire de l'inventaire.

Ces répertoires doivent donc rester à côté du fichier `hosts.yml` dans la source privée.

L'option `-i` sélectionne la source pour la commande en cours et remplace l'inventaire par défaut configuré ou exporté.

### Méthode 2 — Utiliser ANSIBLE_INVENTORY

Pour éviter de répéter l'option `-i`, définir la variable d'environnement `ANSIBLE_INVENTORY` :

```bash
export ANSIBLE_INVENTORY="/chemin/vers/inventaires-prives/inventories/production/hosts.yml"
```

Les commandes Ansible exécutées depuis ce terminal utilisent alors cet inventaire, sauf si tu sélectionnes une autre source avec `-i`. Les exemples des guides utilisent cette sélection ou la valeur par défaut d'`ansible.cfg`. Si tu préfères `-i`, répète l'option dans chaque commande, du contrôle au déploiement.

```bash
ansible-inventory --graph

ansible-playbook playbooks/preflight.yml --limit nexus
```

Pour afficher la configuration Ansible effective :

```bash
ansible-config dump --only-changed
```

Pour revenir à l'inventaire configuré dans `ansible.cfg` :

```bash
unset ANSIBLE_INVENTORY
```

Cette méthode est particulièrement adaptée aux Git worktrees.

Les rôles et playbooks restent ceux du worktree courant, tandis que les variables réelles proviennent de l'inventaire privé.

### Méthode 3 — Utiliser un lien symbolique

Un lien symbolique nommé `private` peut également être créé à la racine d'un worktree.

Sur un worktree qui ne possède pas encore d'entrée nommée `private` :

```bash
ln -sT \
    "/chemin/vers/inventaires-prives" \
    private
```

Vérifier sa destination :

```bash
readlink -f private
```

Le fichier `.gitignore` exclut les entrées nommées `private`, y compris les liens symboliques.

Il est alors possible de sélectionner l'inventaire par ce chemin :

```bash
export ANSIBLE_INVENTORY="$PWD/private/inventories/production/hosts.yml"
```

Le lien symbolique ne change pas automatiquement l'inventaire utilisé par Ansible.

Il faut toujours le sélectionner via `-i`, `ANSIBLE_INVENTORY` ou une configuration appropriée.

Un lien par worktree suffit. Il n'est pas nécessaire de créer un lien distinct pour chaque fichier privé si l'inventaire externe est explicitement sélectionné.

### Précautions avec les worktrees

Avant toute intervention :

```bash
git branch --show-current
git status --short
ansible-inventory --graph
```

Ces commandes permettent de vérifier :

- La branche Git utilisée.
- Les modifications locales.
- Les groupes et équipements administrés.

Les différents worktrees peuvent utiliser un même inventaire privé. Toutefois, une modification de ses variables devient alors visible depuis tous les worktrees qui l'utilisent.

Une branche en développement peut également attendre des variables différentes de celles utilisées dans `main`.

Pour tester une évolution susceptible de modifier significativement le comportement d'un rôle, utiliser un inventaire de staging ou une copie de travail sécurisée des variables nécessaires.

Le partage de l'inventaire ne doit pas conduire à exécuter involontairement une configuration expérimentale sur un équipement de production.

## Sélectionner un environnement

### Production

```bash
export ANSIBLE_INVENTORY="/chemin/vers/inventaires-prives/inventories/production/hosts.yml"

ansible-inventory --graph
```

### Staging

```bash
export ANSIBLE_INVENTORY="/chemin/vers/inventaires-prives/inventories/staging/hosts.yml"

ansible-inventory --graph
```

Utilise l'exemple de staging si tu disposes d'un inventaire de test. Vérifie que le fichier sélectionné existe et que les groupes et alias correspondent à l'environnement voulu.

La sélection explicite d'un inventaire permet également d'éviter de modifier `ansible.cfg` à chaque changement d'environnement.

## Vérifier l'inventaire avant une intervention

Afficher les groupes :

```bash
ansible-inventory --graph
```

Vérifier la syntaxe du playbook :

```bash
ansible-playbook playbooks/configure.yml --syntax-check
```

Vérifier les hôtes ciblés :

```bash
ansible-playbook playbooks/configure.yml \
    --limit nexus \
    --list-hosts
```

Pour Nexus, le résultat doit annoncer :

- Aucun hôte dans le bloc `vps`.
- Nexus dans le bloc `lan`.

Vérifier ensuite la connexion et les droits administratifs :

```bash
ansible-playbook playbooks/preflight.yml \
    --limit nexus \
    --ask-vault-pass
```

Le graphe, la syntaxe et la liste des hôtes sont des contrôles locaux. `preflight.yml` et une simulation avec `--check` peuvent ouvrir une connexion à la cible. Sans secret Vault nécessaire à l'exécution, omets `--ask-vault-pass`.

Si le mot de passe sudo n'est pas fourni par l'inventaire, ajouter `--ask-become-pass`.

Éviter de publier les sorties détaillées contenant des variables privées.

## Protection des données privées

Le fichier [.gitignore](../../.gitignore) exclut notamment :

```gitignore
inventories/*/hosts.yml
inventories/*/host_vars/
inventories/*/group_vars/

private

.vault_pass
.vault_password
.env
*.pem
*.key
```

Pour vérifier pourquoi une entrée est ignorée :

```bash
git check-ignore -v inventories/production/hosts.yml
git check-ignore -v private
```

Vérifier également qu'aucun fichier privé n'est déjà suivi :

```bash
git ls-files -- \
    inventories/production/hosts.yml \
    inventories/production/host_vars \
    inventories/production/group_vars \
    private
```

Une règle `.gitignore` ne retire pas automatiquement un fichier déjà versionné.

Elle ne constitue pas non plus une protection cryptographique.

Les inventaires privés doivent rester protégés par les permissions du système de fichiers et Ansible Vault pour les variables sensibles.

Il est recommandé de conserver une sauvegarde indépendante et protégée des éléments nécessaires à la reconstruction de l'infrastructure.

## Documentation associée

- [Première exécution](premiere-execution.md)
- [Organisation et utilisation des rôles](roles.md)
- [Configuration DNS de Nexus](nexus-dns.md)
- [Journalisation persistante sur Nexus](nexus-journald.md)
- [Réseau privé WireGuard](wireguard.md)
