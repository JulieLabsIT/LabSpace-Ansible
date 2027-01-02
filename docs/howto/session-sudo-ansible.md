# Utiliser une session sudo temporaire pour Ansible

Sur Aetherion v2, le chantier associe deux mécanismes. Le [rôle sudo](../../roles/sudo/README.md) installe PAM-RSSH et les clés publiques autorisées. Le [playbook pre-ansible-sudo.yml](../../playbooks/pre-ansible-sudo.yml) prépare une politique pour `sudo.ws` et ouvre sur demande une fenêtre d'administration avec un cache sudo global au compte, partagé entre ses sessions.

## Préparer la cible

- Utilise l'alias d'Aetherion v2 dans [l'inventaire sélectionné](inventaire.md). La cible doit être dans `lan`, hors de `vps`, sous Ubuntu 26.04 avec systemd, et disposer d'un compte de connexion autre que root.
- Vérifie que le compte peut déjà obtenir une élévation avec `/usr/bin/sudo` et un mot de passe. Le rôle attend également `/usr/bin/sudo.ws` et les deux variantes de `visudo`. Garde un accès d'administration indépendant avant toute intervention sur PAM ou sudo.
- Pour le passage par PAM-RSSH, prépare la clé publique dédiée et vérifie que l'agent SSH est joignable depuis la cible pour ce compte. Si tu utilises le transfert d'agent, limite-le à l'hôte concerné et garde la YubiKey disponible si ta clé l'exige.

Dans le fichier `host_vars` de cette cible, à côté de l'inventaire, active la préparation et l'ouverture selon le test prévu.

```yaml
pre_ansible_sudo_enabled: true
pre_ansible_sudo_open_session: true
pre_ansible_sudo_cache_timeout: 2
pre_ansible_sudo_session_duration: 300
```

`pre_ansible_sudo_enabled` autorise la préparation des fichiers et `pre_ansible_sudo_open_session` autorise l'ouverture. Les deux options valent `false` par défaut. Avec la préparation seule, le rôle modifie déjà `/etc/sudo.conf` pour faire pointer `sudo.ws` vers `/etc/sudoers.labspace-ansible`. Cette politique inclut `/etc/sudoers` et un répertoire temporaire sous `/run/labspace-ansible-auth`. Le rôle vérifie le chemin utilisé et prévoit une restauration de `sudo.conf` si la validation échoue après modification.

Le cache expire après 2 minutes d'inactivité par défaut (plage de 1 à 5 minutes). La fermeture est programmée après 300 secondes (plage de 30 à 3 600 secondes). Renseigne ces valeurs comme des entiers YAML.

## Ouvrir et vérifier la session

Depuis la racine du dépôt sur le contrôleur Ansible, remplace `ALIAS_LAN` par l'alias réel. Le premier playbook force l'utilisation de `/usr/bin/sudo` dans les variables du play. `--ask-become-pass` demande le mot de passe d'élévation. Si tes variables sont chiffrées, utilise aussi l'option Vault habituelle à chaque commande.

```bash
ansible-playbook playbooks/pre-ansible-sudo.yml --limit ALIAS_LAN --list-hosts
ansible-playbook playbooks/pre-ansible-sudo.yml --limit ALIAS_LAN --ask-become-pass
```

Le résultat attendu est l'affichage du message d'ouverture et l'état `waiting` du minuteur `labspace-ansible-auth-expiry.timer`. Pour le passage par la session temporaire, utilise `ansible_become_exe: /usr/bin/sudo.ws` pour cet hôte dans l'inventaire. Depuis le même contrôleur, voici une simulation ciblée sur le rôle `common`.

```bash
ansible-playbook playbooks/configure.yml --limit ALIAS_LAN --tags common --check
```

Le bloc LAN vérifie le minuteur avant la collecte des faits, demande une première élévation, puis vérifie la réutilisation du cache avec `sudo.ws -n`. Ces contrôles s'exécutent aussi avec `--check` et peuvent initialiser le cache sur la cible. Une fois la simulation relue, retire `--check` pour appliquer le périmètre retenu, dans une nouvelle fenêtre si la précédente a expiré.

## Contrôler la fermeture

À l'expiration, systemd appelle le script de fermeture pour retirer le fragment sudoers temporaire et invalider le cache du compte. En cas d'échec de `configure.yml` ou de déconnexion du contrôleur, le minuteur poursuit son décompte sur la cible. Une tâche déjà lancée en root peut continuer après l'expiration. La configuration persistante de `sudo.ws` reste en place et systemd-tmpfiles recrée les répertoires vides au démarrage.

Sur la cible, consulte l'état du minuteur et le journal du service de fermeture depuis l'accès d'administration indépendant.

```bash
systemctl show --property=SubState --value labspace-ansible-auth-expiry.timer
journalctl -u labspace-ansible-auth-expiry.service -n 25
```

Pendant la session, attends-toi à voir `waiting`. Après expiration, vérifie dans le journal que le script a terminé, puis vérifie l'absence du fragment `90-labspace-ansible-auth` sous `/run/labspace-ansible-auth/sudoers.ws.d/` et le retour au comportement d'authentification habituel du compte. Si le minuteur a expiré mais que le fragment est encore présent, examine le journal et utilise l'accès indépendant pour diagnostiquer la fermeture avant de retenter une ouverture.

PAM-RSSH a été signalé fonctionnel sur Aetherion v2. Les essais de la chaîne complète, notamment après expiration, déconnexion, échec et redémarrage, restent à consigner dans la [roadmap](../../ROADMAP.md#phase-7--aetherion-v2).
