# Installer et vérifier Docker sur un VPS Ubuntu

Le rôle prépare un hôte Docker. Il installe Docker Engine, sa ligne de commande, containerd, Buildx et le plugin Compose. Le déploiement des applications reste une étape séparée.

## 1. Préparer l’hôte

Le [playbook de configuration](../../playbooks/configure.yml) inclut Docker dans les blocs `vps` et `lan`. Sur les deux périmètres, `docker_manage: true` active la gestion. Le dépôt APT par défaut vise **Ubuntu**. Vérifie sa compatibilité avec la distribution et la version de la cible. Les commandes de ce guide ciblent le VPS `vps01`.

Sur le VPS, relève les noms des interfaces et les routes existantes avant de choisir les réseaux Docker.

```bash
ip -br link
ip -4 route show
```

Dans `host_vars/vps01.yml` à côté de [l’inventaire sélectionné](inventaire.md#gestion-des-inventaires-privés-avec-git-worktrees), adapte les entrées existantes. Cet exemple correspond à un VPS avec une interface externe et un tunnel WireGuard.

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
| [Mise en service](../../roles/docker/tasks/service.yml) | Active containerd, le socket et Docker. Le JSON ou la surcharge systemd déclenchent un redémarrage en cas de changement. Si seul le script change, le rôle l’exécute directement. |
| [Validation](../../roles/docker/tasks/validation.yml) | Vérifie les unités systemd, la configuration, les options de sécurité, le pont par défaut et les règles IPv4 et IPv6. |

### Comment lire le filtrage

Les valeurs par défaut utilisent `127.0.0.1` pour la publication de ports sans adresse explicite sur les ponts concernés. Le [script de filtrage](../../roles/docker/templates/labspace-docker-firewall.sh.j2) traite séparément le trafic transféré vers les ponts Docker. Il s’ajoute à la [gestion UFW](wireguard.md).

Le chemin attendu est `FORWARD → DOCKER-USER → LABSPACE-DOCKER`. Dans cette dernière chaîne, les flux établis ou associés reviennent à la chaîne appelante. Les exceptions IPv4 décrites ci-dessous sont examinées ensuite. Pour chaque interface déclarée, les paquets restants à destination de `docker0` ou d’un pont dont le nom commence par `br-` sont rejetés silencieusement. Le reste revient à la chaîne appelante pour poursuivre le filtrage.

### Autoriser un flux IPv4 vers Traefik

Dans `host_vars`, déclare explicitement `docker_firewall_ingress_interfaces`. Pour ouvrir une exception, adapte cet exemple fictif aux adresses de ton infrastructure.

```yaml
docker_firewall_ingress_interfaces: [eth0, wg0]
docker_firewall_ipv4_exceptions:
  - interface: eth0
    sources: ["192.0.2.0/24"]
    original_destination: "203.0.113.10"
    destination: "172.30.0.10"
    ports: [80, 443]
```

Le rôle génère deux règles dans cet exemple, une par port TCP. La destination d’origine est l’adresse du VPS avant traduction. La destination après traduction est l’IP fixe du conteneur [Traefik](traefik.md). Les règles vérifient le même port avant et après traduction et ciblent les ponts `br-+`. Une correspondance rend la main à `DOCKER-USER` avec `RETURN`. Les autres contrôles de la machine continuent de s’appliquer.

Ces exceptions ne concernent ni IPv6 ni `docker0`. La liste ordonnée sert à la fois au script et au contrôle final. Le rôle normalise le suffixe `/32` de la destination d’origine avant comparaison.

**Limite observée avec Ansible Core 2.20.1** — Avec une liste d’exceptions vide, le rendu local des boucles Jinja a produit une valeur nulle. L’appel à `splitlines()` a alors empêché la génération du script. Si tu rencontres cette erreur, conserve la politique prévue et corrige le traitement de la liste vide avant le déploiement. N’ajoute pas d’autorisation artificielle.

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
