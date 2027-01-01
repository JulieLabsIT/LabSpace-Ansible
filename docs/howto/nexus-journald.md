# Configurer la journalisation persistante sur Nexus

Le rôle `logging` configure le journal système de Nexus. Il est appelé dans le bloc `lan` de [configure.yml](../../playbooks/configure.yml) et reste désactivé tant que `logging_manage` vaut `false`.

## 1. Activer la gestion dans l’inventaire

Après avoir [préparé l’inventaire LAN](nexus-dns.md#1-préparer-linventaire), ajoute cette variable dans `host_vars/nexus.yml` à côté de l’inventaire sélectionné.

```yaml
logging_manage: true
```

Le rôle déploie le fragment `/etc/systemd/journald.conf.d/90-labspace-journald.conf`, qui active le stockage persistant et la compression. Tu peux surcharger les valeurs suivantes dans le même fichier d’inventaire selon l’espace disponible.

| Variable | Valeur par défaut | Usage |
| --- | ---: | --- |
| `logging_system_max_use_mib` | 1 024 Mio | Taille totale du journal persistant |
| `logging_system_keep_free_mib` | 5 120 Mio | Espace libre à préserver sur le système de fichiers |
| `logging_system_max_file_size_mib` | 64 Mio | Taille maximale d’un fichier du journal persistant |
| `logging_runtime_max_use_mib` | 128 Mio | Taille totale du journal temporaire |
| `logging_max_retention_days` | 30 jours | Âge maximal de conservation |
| `logging_max_file_days` | 1 jour | Durée maximale couverte par un fichier avant rotation |

Les limites de taille et de durée doivent être positives. La taille maximale d’un fichier doit rester inférieure ou égale à la taille totale du journal persistant. La durée de 30 jours est un plafond. La rotation et les limites d’espace peuvent réduire l’historique disponible.

## 2. Simuler puis appliquer

Depuis la racine du dépôt, cible Nexus et sélectionne les tâches de journalisation. Le contrôle de compatibilité du rôle `common`, marqué `always`, s’exécute aussi sur Nexus.

```bash
ansible-playbook playbooks/configure.yml --limit nexus --tags logging --list-hosts
ansible-playbook playbooks/configure.yml --limit nexus --tags logging --check --ask-vault-pass
ansible-playbook playbooks/configure.yml --limit nexus --tags logging --ask-vault-pass
```

Omet `--ask-vault-pass` si Nexus n’utilise aucun secret Vault. Si le répertoire du fragment n’existe pas encore, la simulation annonce sa création et saute le déploiement du fichier. Quand le fragment change en exécution réelle, le rôle redémarre journald, transfère les entrées en attente vers le stockage persistant avec `journalctl --flush`, puis vérifie que le service est actif.

## 3. Vérifier le journal sur Nexus

```bash
sudo systemctl is-active systemd-journald.service
sudo journalctl --disk-usage
sudo journalctl --list-boots
sudo journalctl -u dnsmasq.service -n 40 --no-pager
```

Après un redémarrage planifié de Nexus, interroge le journal du démarrage précédent avec `sudo journalctl -b -1 -n 40 --no-pager` pour vérifier la persistance. Repasser `logging_manage` à `false` suspend la gestion par Ansible. Le fragment déjà installé continue de s’appliquer.
