# Configurer les mises à jour et Ubuntu Pro

Le rôle [updates](../../roles/updates/tasks/main.yml) termine la configuration des VPS. Avant de le lancer sur une nouvelle machine, vérifie que ses dépôts fournissent les [paquets demandés](../../roles/updates/defaults/main.yml), notamment `ubuntu-pro-client`. Le contrôle de la famille Debian dans `common` ne vérifie pas leur disponibilité.

## Choisir ce qu’Ansible doit gérer

| Objectif | Réglage |
| --- | --- |
| Différer tout le rôle pendant une configuration complète | Ajouter `--skip-tags updates` à la commande |
| Configurer APT et laisser le rattachement Pro en l’état | Mettre `updates_ubuntu_pro_enabled: false` dans les variables de l’hôte |
| Configurer APT, rattacher le VPS si nécessaire et activer les services demandés | Mettre `updates_ubuntu_pro_enabled: true` et préparer le jeton pour un premier rattachement |

Le tag `updates` couvre les deux parties. Le passer avec `--tags updates` conserve les conditions `when`. Il n’existe pas de tag distinct pour Ubuntu Pro dans ce playbook.

## Lire la politique APT

Le rôle installe les outils de maintenance, écrit [le modèle Jinja](../../roles/updates/templates/90-labspace-updates.conf.j2) dans `/etc/apt/apt.conf.d/90-labspace-updates.conf`, puis démarre et active les minuteurs `apt-daily.timer` et `apt-daily-upgrade.timer`.

Voici les valeurs par défaut que tu peux personnaliser dans `host_vars/vps01.yml` à côté de [l’inventaire sélectionné](inventaire.md#gestion-des-inventaires-privés-avec-git-worktrees). Modifie les clés existantes pour éviter les doublons.

```yaml
updates_package_lists_interval: 1
updates_unattended_interval: 1
updates_autoclean_interval: 7
updates_automatic_reboot: false
```

Les deux premières valeurs demandent une actualisation quotidienne des index et des mises à jour automatiques. Le nettoyage du cache est prévu tous les sept jours. Les minuteurs déterminent les heures de passage. Le modèle ne définit pas les origines de paquets autorisées. Vérifie la configuration APT du VPS si tu veux connaître le périmètre des mises à jour.

Par défaut, le rôle demande de retirer les anciens noyaux inutilisés et les dépendances devenues inutiles pendant la mise à jour. Le nettoyage général des dépendances inutilisées reste désactivé. Prévois les redémarrages nécessaires puisque le redémarrage automatique est désactivé.

## Préparer Ubuntu Pro

Les [tâches Ubuntu Pro](../../roles/updates/tasks/ubuntu_pro.yml) interrogent le client `pro`. Si le VPS est déjà rattaché, elles vérifient son contrat et s’arrêtent en cas de contrat invalide. Sinon, elles demandent un jeton. Pour le chiffrer sur ton poste, utilise la saisie interactive.

```bash
ansible-vault encrypt_string --ask-vault-pass --name vault_updates_ubuntu_pro_token --prompt
```

Utilise le même mot de passe Vault que pour les autres secrets de cet hôte. Place le bloc produit à la racine du fichier de variables de l’hôte, comme dans le [guide de l’inventaire](inventaire.md). Si le jeton est déjà présent et valide, conserve-le.

```yaml
updates_ubuntu_pro_enabled: true
updates_ubuntu_pro_services:
  - esm-infra
  - esm-apps
  - livepatch
```

Le rôle compare cette liste aux services actifs et demande uniquement les activations manquantes. Retirer un nom de la liste laisse le service actif. Repasser l’option à `false` laisse aussi le VPS rattaché.

## Tester sur un seul VPS

Depuis la racine du projet, commence par afficher les tâches sans connexion au serveur.

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --tags updates --list-tasks
```

Lance ensuite la simulation. Elle se connecte au VPS et lit les états disponibles.

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --tags updates --check --ask-vault-pass
```

Si le client est absent, la simulation suppose que le VPS est détaché et qu’aucun service Pro n’est actif. Elle peut donc demander la présence du jeton. Elle ne valide ni ce jeton ni l’éligibilité aux services. Les tâches utilisant `no_log: true` masquent aussi les détails des erreurs.

Pour appliquer la configuration après vérification, exécute la commande suivante. Elle peut rattacher le VPS au contrat associé au jeton.

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --tags updates --ask-vault-pass
```

Sur le VPS, contrôle ensuite les minuteurs et les valeurs effectivement lues par APT. Utilise la dernière commande si tu gères Ubuntu Pro.

```bash
systemctl list-timers --all apt-daily.timer apt-daily-upgrade.timer
apt-config dump | grep -E 'APT::Periodic|Unattended-Upgrade::(Remove-|Automatic-Reboot)'
pro status
```
