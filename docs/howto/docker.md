# Installer et vérifier Docker sur un VPS Ubuntu

Le rôle prépare un hôte Docker. Il installe Docker Engine, sa ligne de commande, containerd, Buildx et le plugin Compose. Le déploiement des applications reste une étape séparée.

## 1. Préparer l’hôte

Le [playbook de configuration](../../playbooks/configure.yml) cible le groupe `vps`. Le dépôt APT par défaut vise **Ubuntu**. Le contrôle de la famille Debian du rôle `common` ne suffit donc pas à confirmer que ce dépôt convient à la cible.

Sur le VPS, relève les noms des interfaces et les routes existantes avant de choisir les réseaux Docker.

```bash
ip -br link
ip -4 route show
```

Dans `inventories/production/host_vars/vps01.yml`, adapte les entrées existantes. Cet exemple correspond à un VPS avec une interface externe et un tunnel WireGuard.

```yaml
docker_manage: true
docker_firewall_ingress_interfaces:
  - eth0
  - wg0
```

- Remplace les noms par ceux des interfaces dont tu veux filtrer le trafic vers les ponts Docker. Une liste vide provoque un échec **après** les étapes d’installation et de configuration. Le rôle ne vérifie pas l’existence de chaque interface.
- Vérifie que le pont `172.29.0.1/24` et la plage `172.30.0.0/16`, découpée en réseaux `/24`, ne chevauchent ni le réseau local ni les routes du VPN.
- Sur une machine déjà équipée, examine `/etc/docker/daemon.json` et conserve une copie avant le premier passage. Le [modèle](../../roles/docker/templates/daemon.json.j2) écrit le dictionnaire `docker_daemon_config` entier. Si tu le redéfinis dans l’inventaire, reprends les [autres clés nécessaires](../../roles/docker/defaults/main.yml). Le rôle ne fusionne pas les deux dictionnaires.

## 2. Sélectionner et simuler le rôle

Depuis la racine du dépôt, vérifie d’abord la cible et la liste des tâches sans connexion au VPS.

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --tags docker --list-hosts
ansible-playbook playbooks/configure.yml --limit vps01 --tags docker --list-tasks
```

Le tag sélectionne les tâches. La condition `when: docker_manage | bool` décide si elles s’exécutent. Les contrôles finaux sont inclus dynamiquement avec `include_tasks`, donc leur détail ne figure pas dans cette liste.

La simulation suivante contacte le VPS. Elle suppose que le mot de passe sudo est chiffré comme dans le [guide d’inventaire](inventaire.md).

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --tags docker --check --ask-vault-pass
```

Lors du premier passage, le nouveau dépôt n’est pas encore utilisable en simulation. Si sa définition change, le rôle ignore l’installation simulée des paquets. L’absence de `dockerd` ou de certains dossiers peut aussi empêcher la simulation des étapes suivantes. Les contrôles finaux sont réservés au déploiement réel.

## 3. Comprendre ce qui va changer

| Étape | Comportement du rôle |
| --- | --- |
| [Dépôt APT](../../roles/docker/tasks/repository.yml) | Lit l’architecture avec `dpkg`, télécharge la clé et écrit `docker.sources` avec le nom de version Ubuntu. Un changement de clé ou de source force le rafraîchissement du cache. |
| [Installation](../../roles/docker/tasks/install.yml) | Demande la présence des paquets. `policy_rc_d: 101` empêche le démarrage automatique pendant cette étape. APT doit pouvoir installer les paquets sans suppression. |
| [Configuration](../../roles/docker/tasks/configure.yml) | Fait vérifier le fichier temporaire par `dockerd --validate` avant son remplacement. Le pilote de journaux `local` utilise une rotation de cinq fichiers de 20 Mo par défaut. |
| [Filtrage](../../roles/docker/tasks/firewall.yml) | Dépose le script et une surcharge systemd. `ExecStartPre` exécute le script avant chaque démarrage du démon. |
| [Mise en service](../../roles/docker/tasks/service.yml) | Active containerd, le socket et Docker. Si le JSON, le script ou la surcharge change, la tâche demande un redémarrage de Docker. |
| [Validation](../../roles/docker/tasks/validation.yml) | Vérifie les unités systemd, la configuration, les options de sécurité, le pont par défaut et les règles IPv4 et IPv6. |

### Comment lire le filtrage

Les valeurs par défaut utilisent `127.0.0.1` pour la publication de ports sans adresse explicite sur les ponts concernés. Le [script de filtrage](../../roles/docker/templates/labspace-docker-firewall.sh.j2) traite séparément le trafic transféré vers les ponts Docker. Il s’ajoute à la [gestion UFW](wireguard.md).

Le chemin attendu est `FORWARD → DOCKER-USER → LABSPACE-DOCKER`. Dans cette dernière chaîne, les flux établis ou associés reviennent à la chaîne appelante. Pour chaque interface déclarée, les autres paquets à destination de `docker0` ou d’un pont dont le nom commence par `br-` sont rejetés silencieusement. Le reste revient à la chaîne appelante pour poursuivre le filtrage.

**Inclure `wg0` filtre aussi les nouvelles connexions provenant du VPN vers ces ponts.** Si un service doit être joignable depuis le tunnel, vérifie son adresse de publication et le chemin réseau avant de modifier les règles.

## 4. Appliquer et contrôler

Sur un serveur qui héberge déjà des conteneurs, prévois un créneau compatible avec un redémarrage du démon. Le tag `docker` seul ne lance pas les rôles `firewall` et `hardening`. Vérifie notamment la disponibilité d’AppArmor et des commandes iptables et ip6tables sur l’hôte.

```bash
ansible-playbook playbooks/configure.yml --limit vps01 --tags docker --ask-vault-pass
```

Pour examiner le résultat directement sur le VPS, utilise ces commandes de lecture.

```bash
systemctl is-active docker.service docker.socket containerd.service
systemctl is-enabled docker.service docker.socket containerd.service
sudo docker info
sudo docker network inspect bridge
docker compose version
docker buildx version
```

Les assertions du rôle attendent notamment AppArmor, seccomp et `no-new-privileges`. Elles comparent aussi le pilote de journaux et `live-restore` aux valeurs demandées. Les deux commandes de version complètent ces assertions pour les plugins.

## 5. Diagnostiquer un échec

Si Docker ne démarre pas, consulte `sudo journalctl -u docker.service -n 60 --no-pager`. Une erreur du script exécuté avant le démarrage peut bloquer le service. Le contrôle `bash -n` vérifie uniquement la syntaxe du script.

Si Ansible signale un ordre de chaînes ou des règles non conformes, compare les résultats dans les deux familles IP.

```bash
for outil in iptables ip6tables; do
  sudo "$outil" -S FORWARD
  sudo "$outil" -S DOCKER-USER
  sudo "$outil" -S LABSPACE-DOCKER
done
```

La validation exige une politique `FORWARD DROP` et les deux sauts en première position. Le script insère les sauts absents, mais ne déplace pas un saut déjà présent et ne fixe pas la politique de `FORWARD`. La comparaison des règles personnalisées tient aussi compte de leur ordre. Relancer le rôle sans changement de fichier ne force pas le redémarrage qui réexécute le script.

Un échec de validation peut survenir après le démarrage de Docker. Passer `docker_manage` à `false` suspend les prochaines interventions du rôle et laisse les paquets, les fichiers et les services en place.
