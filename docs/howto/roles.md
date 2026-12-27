# Lire et modifier un rôle

Un **playbook** associe des hôtes à une suite d’opérations. Dans [configure.yml](../../playbooks/configure.yml), chaque **rôle** regroupe les tâches d’un domaine. Une **tâche** appelle généralement un **module**, par exemple `ansible.builtin.apt` pour les paquets.

## Suivre une modification de bout en bout

Pour changer le fuseau horaire d’un seul VPS, définis `common_timezone: Europe/Paris` dans son fichier `host_vars`. Voici le chemin suivi par Ansible.

1. [defaults/main.yml](../../roles/common/defaults/main.yml) fournit une chaîne vide par défaut.
2. [tasks/main.yml](../../roles/common/tasks/main.yml) importe les tâches du fuseau. La condition `when: common_timezone | length > 0` exige une valeur non vide.
3. [tasks/timezone.yml](../../roles/common/tasks/timezone.yml) transmet cette valeur au module `community.general.timezone`. Si le fuseau change, `notify` envoie la notification `Actualiser cron`.
4. [handlers/main.yml](../../roles/common/handlers/main.yml) reçoit cette notification via `listen`. En fin de phase, il redémarre cron si les informations collectées par `service_facts` indiquent que le service tourne.

Pour examiner la sélection puis simuler ce changement, lance ces commandes depuis la racine.

```bash
ansible-playbook playbooks/configure.yml --list-tags
ansible-playbook playbooks/configure.yml --limit vps01 --tags timezone --list-tasks
ansible-playbook playbooks/configure.yml --limit vps01 --tags timezone --check --ask-vault-pass
```

`--limit` sélectionne les machines et `--tags` sélectionne les tâches. La vérification Debian porte le tag spécial `always`, elle apparaît donc aussi dans cette sélection. Un tag ne force pas une condition `when` à devenir vraie.

## Décoder YAML et Jinja

Extrait simplifié du [rôle users](../../roles/users/tasks/accounts.yml).

```yaml
- name: Configurer les comptes utilisateurs
  ansible.builtin.user:
    name: "{{ item.name }}"
    shell: "{{ item.shell | default('/bin/bash') }}"
    state: present
  loop: "{{ users_accounts }}"
```

- Le tiret ouvre un élément de liste. Utilise des espaces pour l’indentation. Ici, `loop` s’aligne sur le module et les paramètres sont décalés de deux espaces.
- Le premier `name` décrit la tâche dans le terminal. Le second fournit le nom du compte au module.
- `loop` parcourt la liste. À chaque tour, `item` désigne un compte. Les doubles accolades évaluent une expression Jinja. Garde les guillemets quand la valeur commence par des accolades.
- Le filtre `default` fournit un shell si le champ manque. Dans un `when`, écris directement l’expression sans doubles accolades.
- `state: present` décrit l’état souhaité. Une nouvelle exécution à configuration identique devrait laisser un compte déjà conforme intact. C’est le principe d’idempotence.

## Repères pour aller plus loin

| Élément | Exemple du dépôt |
| --- | --- |
| `register`, `changed_when`, `failed_when` | [preflight](../../playbooks/preflight.yml) conserve la sortie de `id -u`, déclare la lecture sans changement et échoue si le résultat diffère de 0. |
| `import_tasks` et `include_tasks` | [users](../../roles/users/tasks/main.yml) importe une liste fixe. [ssh-keys.yml](../../roles/users/tasks/ssh-keys.yml) charge les tâches de clés pour chaque compte à l’exécution. Une liste statique des tâches peut donc être incomplète. |
| `template` | [sysctl.yml](../../roles/hardening/tasks/sysctl.yml) transforme un modèle Jinja du dossier `templates` en fichier de configuration sur le VPS. |
| `block` et `rescue` | [SSH](../../roles/ssh/tasks/hardening.yml) tente de restaurer le fragment précédent en cas d’échec dans le bloc. Cette protection se limite à ce fragment. |

Pour consulter les paramètres d’un module installé, utilise par exemple `ansible-doc ansible.builtin.user` ou `ansible-doc community.general.ufw`.
