# Configurer un premier VPS

Le VPS doit déjà être accessible par SSH avec un compte disposant de sudo et de Python 3 sur la cible. Le rôle `common` vérifie que le système appartient à la famille Debian. Les exemples ciblent uniquement `vps01`.

## 1. Contrôler le poste de travail

```bash
ansible --version
ansible-galaxy collection list community.general
```

Vérifie que la ligne `config file` désigne le fichier du projet. Si la collection requise manque, installe-la avec `ansible-galaxy collection install -r requirements.yml`. Pour [WireGuard](wireguard.md), il faut aussi `ansible.posix`. Le fichier `requirements-git.yml` regroupe les trois collections, dont `community.docker` pour [Traefik](traefik.md).

## 2. Vérifier la cible sans ouvrir de connexion

Sur le contrôleur Ansible, depuis la racine du worktree, [sélectionne ton inventaire](inventaire.md#gestion-des-inventaires-privés-avec-git-worktrees) avant de vérifier le ciblage.

```bash
ansible-inventory --graph
ansible-playbook playbooks/preflight.yml --syntax-check
ansible-playbook playbooks/configure.yml --syntax-check
ansible-playbook playbooks/configure.yml --limit vps01 --list-hosts
```

La dernière commande doit annoncer `vps01` dans le bloc `vps` et zéro hôte dans le bloc `lan`. Si `vps01` est absent, vérifie son alias et son appartenance au groupe `vps`. Le contrôle de syntaxe ne teste ni les identifiants ni l’état du serveur.

## 3. Tester la connexion et sudo

Ouvre d’abord une session SSH avec le compte, le port et l’adresse de l’inventaire. À la première connexion, compare l’empreinte du serveur avec celle fournie par l’hébergeur. Garde cette session ouverte pendant la configuration et vérifie que tu peux accéder à la console de secours.

```bash
ansible-playbook playbooks/preflight.yml --limit vps01 --ask-vault-pass
```

Le mot de passe Vault déchiffre la variable sudo de `vps01`. Le playbook collecte les informations système, teste Python puis vérifie que sudo permet d’obtenir l’identifiant 0. En cas d’échec, corrige la connexion ou les droits avant de continuer.

## 4. Simuler puis appliquer

Si `docker_manage` est actif, vérifie les interfaces et les plages réseau dans le [guide Docker](docker.md). Pour différer cette installation, utilise `--skip-tags docker`. Pour différer aussi les mises à jour, utilise `--skip-tags docker,updates`.

Avant de lancer la configuration complète, vérifie les [options de maintenance APT et Ubuntu Pro](updates.md). Le rôle `updates` inclut le paquet `ubuntu-pro-client` même si le rattachement est désactivé. Pour différer toute cette étape, ajoute `--skip-tags updates` à la simulation et à la commande réelle.

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --check --ask-vault-pass
```

En simulation, les commandes de lecture marquées `check_mode: false` s’exécutent. Un nouveau compte ou paquet reste absent, donc certaines tâches suivantes sont ignorées. Les contrôles de la configuration SSH effective nécessitent une exécution réelle. Ajoute `--diff` uniquement si le contenu des fichiers peut être affiché dans le terminal et ses journaux.

**Avant d’activer SSH ou UFW**, teste une nouvelle connexion par clé avec le compte de l’inventaire. Vérifie sa présence dans `ssh_allowed_users` et le port dans `firewall_ssh_port`. Si tu dois d’abord installer la clé, applique le rôle `users` seul avec `--tags users`, puis teste la connexion. Le modèle SSH désactive l’accès root et les mots de passe.

Quand les changements annoncés te conviennent, lance la configuration réelle.

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --ask-vault-pass
```

Ouvre une deuxième session SSH et teste sudo avant de fermer la première. Relance la simulation pour repérer les changements encore proposés.

## Lire le bilan

| Résultat | Interprétation et vérification |
| --- | --- |
| `ok` | La tâche a réussi. Le compteur récapitulatif inclut aussi les succès avec changement. |
| `changed` | Ansible signale un changement réalisé ou prévu en simulation. |
| `skipped` | Vérifie les conditions `when` et le mode de simulation. |
| `unreachable` | Vérifie l’adresse, le port, la clé et le compte SSH. |
| `failed` | Lis le message de la première tâche en échec. Les changements précédents peuvent être encore en place. |
