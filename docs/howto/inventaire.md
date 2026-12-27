# Ajouter un VPS et gérer les secrets

## Déclarer une cible

Sur un nouveau clone uniquement, initialise l’inventaire sans écraser un fichier existant.

```bash
cd inventories/production
cp -n hosts.example.yml hosts.yml
mkdir -p host_vars
cd ../..
```

Dans `inventories/production/hosts.yml`, ajoute cette entrée sous `all → children → vps → hosts`, au même niveau que `vps01`. Remplace l’adresse d’exemple et le compte par ceux du VPS. Supprime les entrées fictives avant de cibler tout le groupe.

```yaml
vps02:
  ansible_host: 192.0.2.20
  ansible_user: admin
  ansible_port: 22
  ansible_python_interpreter: /usr/bin/python3
```

L’alias `vps02` relie l’inventaire au fichier `inventories/production/host_vars/vps02.yml`. Le nom système peut être différent. Voici un exemple de contenu pour ce fichier.

```yaml
---
common_hostname: web02
common_timezone: Europe/Paris
users_accounts:
  - name: admin
    groups:
      - sudo
    ssh_keys:
      - "{{ lookup('ansible.builtin.file', '~/.ssh/id_ed25519_ansible.pub') }}"
ssh_allowed_users:
  - admin
ssh_hardening_enabled: false
firewall_manage: false
```

Le chemin de la clé **publique** doit exister sur ton poste. Le compte de connexion doit déjà fonctionner avant le lancement du rôle. Pour utiliser la clé privée correspondante, charge-la dans ton agent SSH ou indique son chemin avec `--private-key` à la commande Ansible.

## Choisir où définir une variable

Pour les options de ce projet, pars des valeurs de `roles/<rôle>/defaults/main.yml`. Définis les choix communs dans `inventories/production/group_vars/vps.yml` et les exceptions dans `host_vars/vps02.yml`. Crée le dossier `group_vars` si nécessaire.

Une liste telle que `common_packages` remplace la liste précédente en entier. Pour les paramètres du noyau, le rôle prévoit explicitement une fusion via `hardening_sysctl_overrides`. Passer un interrupteur à `false` peut simplement arrêter la gestion sans annuler les changements déjà appliqués.

## Fournir le mot de passe sudo

Si sudo demande un mot de passe et qu’aucune variable ne le fournit, ajoute `--ask-become-pass` à la commande du playbook. Pour conserver ce mot de passe sous forme chiffrée comme sur `vps01`, lance plutôt cette commande interactive.

```bash
ansible-vault encrypt_string --ask-vault-pass --name ansible_become_password --prompt
```

Saisis le mot de passe Vault puis la valeur sudo à chiffrer quand Ansible la demande. Copie le bloc produit, depuis `ansible_become_password: !vault |`, à la racine du fichier de l’hôte en conservant l’indentation. Remplace l’ancienne entrée si elle existe. Garde le mot de passe Vault hors du dépôt.

```bash
ansible-inventory --graph
ansible-playbook playbooks/preflight.yml --limit vps02 --ask-vault-pass
```

Sans secret Vault pour la cible, omets `--ask-vault-pass`. Évite de publier les sorties détaillées contenant des variables privées.
