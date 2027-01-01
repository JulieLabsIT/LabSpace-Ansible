# Déployer et administrer PostgreSQL 18

Le [playbook PostgreSQL](../../playbooks/postgresql.yml) est indépendant de `configure.yml`. Il utilise Docker Compose pour le conteneur et systemd pour le démarrage et les sauvegardes. Dans ce guide, un **cluster** désigne l’ensemble des bases gérées par une même instance PostgreSQL.

**Choisis le parcours selon l’état du disque.** Si le VPS a déjà hébergé des données, commence par le parcours courant. Un fichier `PG_VERSION` absent peut signaler un volume non monté. Vérifie le stockage avant de conclure que le serveur est neuf.

## 1. Préparer l’inventaire et les accès

[Docker et Compose](docker.md) doivent fonctionner sur le VPS. Depuis la racine du dépôt, vérifie la collection du poste de contrôle et la cible du playbook.

```bash
ansible-galaxy collection list community.docker
ansible-playbook playbooks/postgresql.yml --syntax-check
ansible-playbook playbooks/postgresql.yml --limit vps01 --list-hosts
```

Si nécessaire, installe les collections avec `ansible-galaxy collection install -r requirements.yml`. Vérifie également que Python sur la cible dispose de `requests` pour les modules Docker. Dans `host_vars/<alias>.yml` à côté de [l’inventaire sélectionné](inventaire.md#gestion-des-inventaires-privés-avec-git-worktrees), adapte les variables existantes sans les dupliquer.

```yaml
postgresql_manage: true
labspace_ghcr_username: mon-compte-github
```

| Variable Vault | Quand le rôle la lit |
| --- | --- |
| `vault_labspace_ghcr_pull_token` | Lors du téléchargement réel si l’image demandée manque sur le VPS. Le compte doit pouvoir lire le paquet privé. |
| `vault_postgresql_admin_password` | À l’initialisation uniquement. Le contrôle exige exactement 64 caractères hexadécimaux minuscules, de 0 à 9 et de a à f. |
| `vault_postgresql_backup_healthchecks_url` | Quand la [supervision des sauvegardes](postgresql-sauvegardes.md) est activée. |

Pour ajouter un secret manquant, utilise la saisie interactive. Par exemple, pour le jeton du registre, lance cette commande et copie le bloc chiffré dans les [variables privées](inventaire.md).

```bash
ansible-vault encrypt_string --ask-vault-pass --name vault_labspace_ghcr_pull_token --prompt
```

Remplace le nom de variable pour les autres secrets. Le rôle [télécharge l’image](../../roles/postgresql/tasks/image.yml) identifiée par son digest SHA-256 et place les identifiants Docker dans un dossier temporaire sous `/run`. Le bloc Ansible `always` tente de nettoyer ce dossier même après un échec.

## 2. Repérer les fichiers sur le VPS

| Emplacement par défaut | Utilité |
| --- | --- |
| `/etc/labspace/compose/02-postgresql` | Projet Compose et dossier `config` monté en lecture seule. |
| `/var/lib/labspace/postgresql/18/docker` | Données persistantes sur le VPS, dont le marqueur `PG_VERSION`. |
| `/var/lib/postgresql/18/docker` | Même dossier vu depuis le conteneur, désigné par `PGDATA`. |
| `/etc/labspace/secrets/postgresql` | Secret temporaire de création et, si activée, URL Healthchecks. |
| `/var/backups/labspace/postgresql` | Archives logiques locales. |

Sur le VPS, pour un cluster existant, vérifie le montage et la version avant d’appliquer des changements.

```bash
sudo findmnt -T /var/lib/labspace/postgresql
sudo cat /var/lib/labspace/postgresql/18/docker/PG_VERSION
```

La version attendue est `18`. Le [contrôle du stockage](../../roles/postgresql/tasks/storage.yml) refuse les chemins incompatibles et une version majeure différente. Modifier `postgresql_major_version` ne convertit pas les données.

## 3. Choisir le mode de déploiement

### Parcours courant pour une installation existante

Depuis le poste Ansible, simule puis examine les changements. Une modification de Compose, des fichiers de configuration ou de l’unité systemd peut redémarrer le service. Avant une intervention sensible, vérifie qu’une [sauvegarde testée](postgresql-sauvegardes.md) est disponible.

```bash
ansible-playbook playbooks/postgresql.yml --limit vps01 --check --ask-vault-pass
```

Une fois les changements vérifiés, applique la configuration.

```bash
ansible-playbook playbooks/postgresql.yml --limit vps01 --ask-vault-pass
```

La simulation ne télécharge pas l’image et ne teste pas le jeton GHCR. Elle ignore l’initialisation, les contrôles SQL et le démarrage des services. Sur un serveur neuf, certaines copies peuvent aussi échouer si leur répertoire parent est seulement simulé.

### Première création sur un stockage neuf vérifié

Utilise uniquement cette branche si tu as confirmé la cible, le montage attendu et l’absence de données à récupérer. Remplace `vps02` par l’alias **du nouveau serveur**. Le paramètre `-e` autorise la création pour une exécution sans modifier l’inventaire.

```bash
ansible-playbook playbooks/postgresql.yml --limit vps02 --check --ask-vault-pass -e '{"postgresql_initialize":true}'
```

Si les contrôles confirment que le stockage est prêt, lance la création réelle.

```bash
ansible-playbook playbooks/postgresql.yml --limit vps02 --ask-vault-pass -e '{"postgresql_initialize":true}'
```

Le rôle autorise uniquement les répertoires attendus dans le stockage neuf. Il vérifie le secret administrateur et lance [l’initialisation](../../roles/postgresql/tasks/bootstrap.yml) en quatre étapes.

1. Écrire `config/.bootstrap-pending` pour signaler le début de l’opération.
2. Combiner `compose.yml` et `compose.bootstrap.yml` pour utiliser le secret et le point d’entrée de création.
3. Vérifier la version créée, retirer le marqueur puis recréer le conteneur avec le seul fichier permanent.
4. Supprimer le fichier de mot de passe temporaire et la surcharge Compose après le démarrage réussi.

Pour les passages suivants, omets `postgresql_initialize`. Modifier le secret Vault après cette phase ne change pas le mot de passe du compte SQL existant.

**Si la création est interrompue**, conserve les fichiers pour le diagnostic. La présence simultanée de `PG_VERSION` et du marqueur bloque la reprise automatique. Consulte les journaux et vérifie le volume, la version et l’état du conteneur avant toute intervention. Ne supprime pas le marqueur ou les données pour forcer un redémarrage.

## 4. Vérifier le service et comprendre les accès

Sur le VPS, utilise les noms par défaut suivants.

```bash
sudo systemctl status labspace-postgresql.service --no-pager
sudo journalctl -u labspace-postgresql.service -n 60 --no-pager
sudo docker logs --tail 40 postgres
sudo docker exec --user postgres postgres psql -X -w -U postgres -d postgres -c 'SELECT current_database(), current_user, version();'
```

Le premier `postgres` après `--user` est le compte système du conteneur. Le suivant est le nom du conteneur. Dans `psql`, `-U` sélectionne le rôle SQL et `-d` la base. Sans adresse TCP, le compte administrateur passe par le socket Unix et l’authentification `peer`.

Le [réseau Docker](../../roles/postgresql/tasks/network.yml) est interne par défaut, avec le nom `labspace-db` et le sous-réseau `172.30.2.0/24`. Le port 5432 n’est pas publié sur le VPS. Les [règles pg_hba.conf](../../roles/postgresql/templates/pg_hba.conf.j2) refusent le compte `postgres` en TCP, même depuis la boucle locale. Une application doit disposer de son propre rôle SQL et rejoindre le réseau prévu. Le rôle Ansible ne provisionne pas ces comptes.

Les [validations](../../roles/postgresql/tasks/validation.yml) contrôlent notamment l’image, la santé du conteneur, le réseau unique, l’absence de port publié, les chemins actifs, SCRAM, les erreurs de règles HBA et le refus explicite de l’administration TCP. Après un premier déploiement, passe au [contrôle des sauvegardes et au test de restauration](postgresql-sauvegardes.md).
