# AGENTS.md — LabSpace-Ansible

## Mission et périmètre

LabSpace-Ansible automatise la configuration, la sécurisation, la maintenance et la reconstruction des équipements Linux de LabSpace. L'infrastructure comprend des VPS, des serveurs internes, des machines virtuelles et des équipements ARM64. Les rôles doivent rester adaptés à la fonction de chaque machine.

L'objectif est une infrastructure fiable au service des projets applicatifs, notamment ElpisDD, et non une automatisation exhaustive au détriment de leur avancement.

Respecter les instructions globales de Julie. Rédiger en français les explications, la documentation et les commentaires destinés aux mainteneurs ; conserver les identifiants techniques dans leur forme conventionnelle.

## Contexte à consulter avant de travailler

- `README.md` : architecture, rôles, démarrage et périmètres validés.
- `ROADMAP.md` : priorités, jalons, validations restantes et critères de clôture.
- `CHANGELOG.md` : historique des évolutions et résultats significatifs.
- `docs/howto/` : procédures d'installation, d'exploitation et de diagnostic.
- `ansible.cfg`, `requirements.yml`, `requirements-git.yml` : configuration du contrôleur et dépendances.
- `playbooks/` : ciblage, ordre des rôles et tags.
- `roles/<rôle>/defaults/main.yml` et `tasks/main.yml` : paramètres et comportement effectifs du rôle.

Lire uniquement les fichiers pertinents pour la tâche. Le code versionné établit le comportement implémenté ; la documentation et les tests établissent ce qui est documenté et validé. Signaler les écarts entre ces sources plutôt que de supposer qu'elles sont toutes à jour.

## Mémoire de projet — repères à revalider

- Aegis (`vps01`) est le VPS destiné aux services publics. Son socle Ubuntu, Docker, Traefik, la page de maintenance et PostgreSQL disposent de validations V1. La rétention et les validations complémentaires des sauvegardes ne sont pas à déclarer terminées sans preuves.
- Nexus (`nexus`) est un Raspberry Pi 5 sous Raspberry Pi OS Lite 64 bits, basé sur Debian 13. Il assure le DNS interne et le tunnel WireGuard vers Aegis. Son chantier fonctionnel DNS et journalisation a été clôturé début janvier 2027 ; la reconstruction intégrale et certains contrôles après redémarrage restent distincts.
- Aetherion héberge l'environnement de développement et le contrôleur Ansible. La préparation d'Aetherion v2 puis la migration depuis Aetherion v1 constituent la priorité connue à cette date, avant la reprise des travaux Aegis et ElpisDD.
- Les environnements de développement peuvent être indisponibles lorsque le poste ou l'hôte local est arrêté. Ne pas les traiter comme des services publics de production ou proposer de les exposer automatiquement.
- Les groupes actuels principaux sont `vps`, `lan` et `wireguard`. Le même alias peut appartenir à plusieurs groupes. Ne pas inventer d'alias pour un équipement absent de l'inventaire.

Ces repères ne constituent pas une preuve de l'état réel des serveurs. Consulter le README, la roadmap, le code et les résultats de tests récents avant toute décision. Mettre à jour ces repères seulement lorsqu'ils ne correspondent plus à l'architecture et avec l'accord de Julie ; les progrès détaillés restent dans la roadmap et le changelog.

## Git et worktrees

- Travailler dans le worktree de la branche indiqué par Julie, ou celui du répertoire courant. Vérifier `git worktree list`, `git status -sb` et les différences pertinentes avant d'éditer.
- Le checkout principal reste sur `main`. Ne pas modifier directement `main` si un chantier est isolé dans une branche dédiée, sauf instruction explicite.
- Réutiliser le worktree existant. Ne pas créer de nouvelle branche, déplacer un worktree ou fusionner des branches sans demande explicite. Les chemins de l'environnement personnel sont fournis par les instructions globales, pas par ce dépôt.
- Préserver les fichiers modifiés et non suivis de Julie. Limiter les changements au périmètre demandé.
- Ne pas créer de commit, push, pull request, merge ou tag sans autorisation explicite. Proposer un message de commit conventionnel en français lorsqu'un changement est prêt.

## Inventaires et secrets

- Les modèles d'inventaire et les exemples fictifs sont versionnés ; les inventaires réels, `host_vars`, `group_vars` et le répertoire ou lien `private` ne le sont pas.
- Utiliser l'inventaire réellement sélectionné par Julie (`-i`, `ANSIBLE_INVENTORY` ou `ansible.cfg`). Ne pas supposer que les fichiers privés sont présents dans chaque worktree ; ne pas créer ou modifier la source privée commune sans demande spécifique.
- Lorsque nécessaire, vérifier uniquement l'organisation avec `ansible-inventory --graph`. Ne pas afficher un inventaire complet ou des variables sensibles dans un rapport.
- Pour les contrôles locaux sans secrets, préférer un inventaire temporaire fictif, isolé de la production. Ne jamais utiliser un hôte d'exemple pour un déploiement réel.
- Protéger les secrets avec Ansible Vault ; ne pas les déchiffrer, afficher, recopier ou versionner inutilement. Les tâches manipulant des secrets doivent limiter les sorties (`no_log: true`, `diff: false` lorsque pertinent) et protéger les fichiers sur la cible.
- Ne pas introduire d'adresse réelle, de mot de passe, de clé privée, de jeton ou de chemin personnel dans un exemple public. Utiliser des adresses réservées à la documentation lorsqu'une adresse est nécessaire.

## Conventions Ansible

- Utiliser du YAML lisible, une indentation cohérente, les noms de tâches et commentaires pédagogiques en français. Préserver les commentaires utiles existants et expliquer les conditions non évidentes.
- Utiliser les noms pleinement qualifiés des modules (`ansible.builtin.*`, `community.general.*`, etc.) et respecter les versions des collections déclarées dans les fichiers de dépendances.
- Préférer un module déclaratif à une commande shell lorsqu'il permet réellement d'obtenir l'état recherché. Pour une commande nécessaire, utiliser `argv` si pertinent, contrôler les codes de retour et déclarer correctement `changed_when`/`failed_when` ; ne pas masquer un changement réel pour obtenir artificiellement `changed=0`.
- Employer `defaults/main.yml` pour les options configurables, avec des préfixes cohérents (`dns_*`, `docker_*`, etc.). Documenter les valeurs, leur type, leurs conditions et les conséquences d'une désactivation. Ne pas écraser a priori les paramètres privés d'un hôte.
- Vérifier les prérequis, la compatibilité effective de la distribution, les interfaces et l'état attendu avant les opérations sensibles. Une famille Debian commune n'implique pas que tous les paquets et comportements d'Ubuntu soient disponibles sur Debian.
- Préférer l'idempotence, les templates validés avant installation, les handlers conditionnels et les contrôles fonctionnels. Ne redémarrer un service que si nécessaire.
- Respecter le mode check : anticiper les dépendances absentes lors d'une première installation, distinguer les lectures autorisées et les écritures, et expliquer les validations qui ne peuvent pas être réalisées en simulation.
- Garder des tags utiles et cohérents ; vérifier leurs effets en tenant compte des conditions `when` et des inclusions dynamiques.
- Ne pas ajouter de fonctionnalités, rôles ou dépendances non demandés uniquement pour améliorer une métrique ou anticiper un besoin hypothétique.

## Périmètres des playbooks et compatibilité

- `configure.yml` contient des blocs adaptés aux groupes `vps` et `lan`. Vérifier son contenu actuel avant de modifier l'ordre des rôles ou leur périmètre.
- `wireguard.yml` cible le groupe `wireguard` et prépare le pare-feu avant le tunnel. `wireguard-return.yml` concerne la route de retour locale et doit être utilisé sur la machine de contrôle prévue, avec les paramètres réseau vérifiés.
- Les rôles Docker, Traefik et PostgreSQL ne sont pas automatiquement adaptés à tous les hôtes. Le rôle `updates` demande actuellement `ubuntu-pro-client` par défaut : ne pas appliquer tel quel à Debian et ne pas modifier le rôle LAN sans tenir compte de cette différence.
- `--tags` sélectionne des tâches, pas les machines. Utiliser `--limit <alias>` pour isoler explicitement l'hôte voulu.
- Une option de gestion à `false` peut empêcher un prochain déploiement sans désinstaller le service ni annuler les fichiers ou règles précédemment appliqués.

## Sécurité et exploitation

- Aucun déploiement, redémarrage, modification de pare-feu, changement DNS/réseau, rotation de clé, manipulation de sauvegarde ou action sur un serveur réel sans demande explicite de Julie. Une simulation Ansible peut contacter les cibles et certaines tâches s'exécutent même en mode check : ne pas la lancer sur production sans accord.
- Pour une modification SSH, réseau, UFW ou Docker, prévoir un accès indépendant, un moyen de secours et un retour arrière. Ne pas ouvrir un service au-delà du périmètre prévu pour contourner un échec.
- Maintenir la séparation entre le filtrage de l'hôte, le trafic routé et les règles Docker. Vérifier les ports et interfaces réellement utilisés, les flux de retour et les conséquences IPv4/IPv6 selon le changement.
- La publication publique d'un service doit être explicite. Ne pas exposer les bases de données, services internes ou interfaces d'administration. Préserver les politiques Cloudflare, Traefik, AOP et les exceptions Docker appropriées.
- Ne pas supprimer de données, volumes, archives ou marqueurs de bootstrap pour forcer le déploiement. Valider sauvegarde, restauration et retour arrière avant intervention sensible. Ne pas activer la rétention réelle sans ses tests prévus.
- Ne pas appliquer partout le durcissement d'un VPS public : définir les risques et les besoins réels de chaque équipement.

## Validation

Pour chaque changement, adapter les vérifications à sa portée. Ne pas imposer un contrôle général coûteux pour une correction documentaire.

1. Vérifier le diff Git et les prérequis pertinents.
2. Pour les playbooks modifiés, exécuter les contrôles de syntaxe et les tests locaux pertinents si Ansible et ses collections sont disponibles. Utiliser au besoin un inventaire fictif isolé.
3. Vérifier la sélection des hôtes et des tâches (`--list-hosts`, `--list-tasks`) lorsque le ciblage ou les tags changent.
4. Proposer à Julie les commandes de simulation ciblées et d'application réelle, en indiquant le worktree, la cible et les risques. Ajouter `--diff` uniquement lorsque son contenu peut être affiché sans révéler de secret.
5. Vérifier les résultats fonctionnels, puis l'idempotence par une nouvelle exécution. Un rafraîchissement du cache APT peut constituer un changement légitime.
6. Pour les composants concernés, vérifier la persistance après redémarrage lorsque celui-ci est autorisé et nécessaire.
7. Restituer les contrôles effectivement exécutés, leurs résultats et ceux qui restent à la charge de Julie. Ne pas confondre code présent, syntaxe correcte, simulation, déploiement réel, idempotence et restauration complète.

Exemples de commandes à adapter à la tâche et à l'inventaire autorisé :

```bash
ansible-playbook playbooks/configure.yml --syntax-check
ansible-playbook playbooks/configure.yml --limit nexus --list-hosts
ansible-playbook playbooks/configure.yml --limit nexus --tags dns --list-tasks
```

Les commandes ci-dessus ne testent ni la connexion SSH ni l'état des services distants. Ne pas installer de dépendances globales ou modifier l'environnement de Julie simplement pour pouvoir annoncer un test réussi.

## Documentation et clôture

- Maintenir la documentation en français et la synchroniser avec les changements significatifs demandés. Le README donne l'architecture et le démarrage rapide ; la roadmap suit les travaux futurs ; le changelog consigne les changements réalisés ; les guides howto expliquent les procédures concrètes.
- Décrire le rôle des commandes, où les exécuter, les prérequis, les variables à adapter, les résultats attendus, les limites et les moyens de diagnostic. Préserver les liens et ancres existants ou les corriger si nécessaire.
- Distinguer les tâches bloquantes, les améliorations facultatives et les futurs chantiers. Ne pas élargir le périmètre au-delà de la priorité définie par Julie.
- Ne cocher une case de validation dans la roadmap qu'avec un résultat constaté ou fourni par Julie. Dans le changelog, distinguer les fonctionnalités implémentées de leur validation réelle et conserver l'historique.
- À la fin d'un travail, résumer les fichiers modifiés, les décisions, les tests effectués, les risques ou limites et les prochaines commandes utiles. Proposer un commit conventionnel sans l'exécuter sauf demande explicite.
