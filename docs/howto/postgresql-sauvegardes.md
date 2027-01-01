# Sauvegarder PostgreSQL et tester une restauration

Le [rôle PostgreSQL](postgresql.md) installe les scripts et active un minuteur systemd. **Un minuteur actif ne prouve pas qu’une sauvegarde est exploitable.** Vérifie la dernière exécution, puis teste une archive dans une instance isolée. Les commandes de ce guide s’exécutent sur le VPS, sauf les modifications d’inventaire.

## 1. Contrôler le calendrier et la dernière exécution

```bash
sudo systemctl list-timers --all labspace-postgresql-backup.timer
sudo systemctl cat labspace-postgresql-backup.service
sudo journalctl -u labspace-postgresql-backup.service -n 80 --no-pager
sudo ls -lt /var/backups/labspace/postgresql/
```

Le [minuteur](../../roles/postgresql/templates/labspace-postgresql-backup.timer.j2) est programmé à **03 h 15, heure de Paris**, avec une précision d’une minute. `Persistent=true` permet le rattrapage d’une échéance manquée. Le service exige que Docker et PostgreSQL soient déjà actifs. Sa durée de démarrage maximale est configurée à une heure par défaut.

Le service est de type `oneshot`. Après exécution, consulte le résultat et les journaux plutôt que de rechercher un processus de sauvegarde permanent.

```bash
sudo systemctl show labspace-postgresql-backup.service -p Result -p ExecMainStatus
```

## 2. Vérifier la rétention avant un lancement manuel

Les options suivantes reproduisent les [valeurs par défaut](../../roles/postgresql/defaults/main.yml). Elles se règlent dans les variables Ansible de l’hôte.

```yaml
postgresql_backup_retention_days: 14
postgresql_backup_retention_minimum: 3
postgresql_backup_retention_apply: false
```

Le [script de rétention](../../roles/postgresql/templates/labspace-postgresql-backup-retention.sh.j2) protège les trois sauvegardes les plus récentes, même anciennes. Parmi les autres, il conserve celles qui ont au plus 14 jours. Il se base sur l’horodatage UTC du nom du dossier. Si des archives sont expirées, il vérifie les empreintes des trois sauvegardes protégées avant de poursuivre.

Pour afficher les décisions sans supprimer d’archive, exécute directement le script en simulation.

```bash
sudo /usr/local/sbin/labspace-postgresql-backup-retention --dry-run
```

Vérifie la ligne `ExecStartPost` du service installé. Avec `--apply`, chaque sauvegarde réussie est suivie d’une suppression réelle des archives expirées hors du minimum protégé. Avec `--dry-run`, la sauvegarde est bien créée et le nettoyage est simulé. La simulation manuelle ci-dessus ne modifie pas le réglage du service.

## 3. Lancer et examiner une sauvegarde

Après vérification de la rétention et de l’espace disponible, lance le même service que le minuteur. Cette opération peut aussi envoyer les notifications Healthchecks.

```bash
sudo df -h /var/backups/labspace/postgresql
sudo systemctl start labspace-postgresql-backup.service
sudo journalctl -u labspace-postgresql-backup.service -n 50 --no-pager
```

Le [script de sauvegarde](../../roles/postgresql/templates/labspace-postgresql-backup.sh.j2) prend un verrou exclusif, prépare un dossier caché `.partial.*` puis publie le résultat sous un nom de la forme `postgresql-20261229T021500Z`. Le suffixe `Z` indique UTC. Une erreur avant le renommage empêche la publication du dossier final.

| Fichier | Contenu ou contrôle |
| --- | --- |
| `metadata.txt` | Identifiant système et version du cluster source. |
| `globals.sql` | Objets globaux exportés par `pg_dumpall`, notamment les rôles. Traite ce fichier comme un secret. |
| `databases.txt` | Bases exportées, hors `template0` et `template1`. |
| `<base>.dump` | Archive par base au format personnalisé. Le script lit son catalogue avec `pg_restore --list`. |
| `SHA256SUMS` | Empreintes des fichiers vérifiées avant publication. |

Les bases sont exportées successivement. Ces archives logiques locales ne fournissent pas de restauration à un instant précis. Le rôle ne les transfère pas hors du VPS. Prévois une copie protégée sur un autre système pour couvrir la perte du serveur.

## 4. Tester une restauration isolée

Choisis un dossier complet dans la liste de l’étape 1. Remplace le nom d’exemple par celui de l’archive choisie. Prévois assez d’espace sur le stockage Docker pour une seconde instance et ses données.

```bash
sudo /usr/local/sbin/labspace-postgresql-restore-test /var/backups/labspace/postgresql/postgresql-20261229T021500Z
```

Le [test](../../roles/postgresql/templates/labspace-postgresql-restore-test.sh.j2) est manuel. Il demande un sous-dossier direct de la racine des sauvegardes.

1. Il vérifie les empreintes et la liste des bases.
2. Il récupère l’identifiant de l’image du conteneur source. Ce conteneur doit encore exister. Le script utilise le chemin de données de PostgreSQL 18.
3. Il lance `labspace-postgresql-restore-test` sans réseau, avec un volume temporaire et un compte administrateur distinct.
4. Il restaure les objets globaux puis les bases dans cette instance. Il vérifie chaque connexion et, si `labspace_backup_probe.dump` existe, la valeur témoin `1|LabSpace-restore-ok`.
5. Il annonce `LabSpace: restauration validée.` puis tente de supprimer le conteneur, son volume et les secrets temporaires. Vérifie aussi que la commande se termine sans erreur.

La version du script présente dans le dépôt prend un verrou partagé sur le fichier que les scripts de sauvegarde et de rétention verrouillent en exclusif. Si l’un des deux détient le verrou, la restauration s’arrête. Tant que la restauration le détient, ces deux opérations ne peuvent pas prendre le verrou exclusif. La présence de cette version sur la cible et l’exclusion mutuelle restent à confirmer avant d’activer la suppression réelle des archives.

Ce test ne remplace aucune base de production. Il dépend de l’image locale et du conteneur source. Une reprise après perte totale du serveur nécessite donc une procédure distincte.

## 5. Comprendre les notifications et les échecs

Avec `postgresql_backup_healthchecks_enabled: true`, renseigne `vault_postgresql_backup_healthchecks_url` dans [Vault](inventaire.md). Le [script de notification](../../roles/postgresql/templates/labspace-postgresql-backup-notify.sh.j2) attend une URL HTTPS sur `hc-ping.com` suivie d’un UUID. Il transmet le début puis le résultat du service. Le préfixe `-` des commandes de notification dans [l’unité systemd](../../roles/postgresql/templates/labspace-postgresql-backup.service.j2) permet au traitement de continuer si l’envoi échoue.

| Symptôme | Première vérification |
| --- | --- |
| Opération déjà en cours | Consulter le journal et attendre la fin de la sauvegarde, de la restauration ou de la rétention qui détient le verrou. |
| Empreinte incorrecte | Conserver les archives, identifier le fichier affecté et tester une autre copie avant tout nettoyage. |
| Archive créée mais service en échec | Examiner les lignes de rétention après la création de l’archive. |
| Aucune notification reçue | Vérifier le journal et l’activation de la supervision sans afficher l’URL secrète. |
