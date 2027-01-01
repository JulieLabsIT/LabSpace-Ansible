# Configurer le DNS du réseau local sur Nexus

[configure.yml](../../playbooks/configure.yml) contient deux blocs. Le premier cible `vps`. Le second applique les rôles `common`, `users`, `ssh`, [`logging`](nexus-journald.md) et `dns` dans cet ordre au groupe `lan`. **Garde `--limit nexus` pour intervenir uniquement sur Nexus.** Ajoute `--tags dns` pour sélectionner les tâches DNS.

## 1. Préparer l’inventaire

[Sélectionne ton inventaire](inventaire.md#gestion-des-inventaires-privés-avec-git-worktrees) ou [initialise-en un](inventaire.md#déclarer-une-cible) si nécessaire. Dans le fichier d’inventaire sélectionné, ajoute ce bloc sous `all.children`, au même niveau que `vps`. Les valeurs sont fictives. Si Nexus appartient déjà à `wireguard`, réutilise le même alias et définis ses paramètres de connexion une seule fois.

```yaml
lan:
  hosts:
    nexus:
      ansible_host: 192.0.2.3
      ansible_user: admin
```

Règle les deux adresses dans `host_vars/nexus.yml` à côté de l’inventaire sélectionné. Nexus répond aux requêtes DNS. Aetherion héberge les services vers lesquels les noms locaux doivent pointer.

```yaml
nexus_lan_ip: "192.0.2.3"
aetherion_lan_ip: "192.0.2.10"
dns_manage: true
dns_listen_address: "{{ nexus_lan_ip }}"
dns_lan_interface: "enp1s0"
dns_upstream_servers:
  - "192.0.2.53"
dns_local_domain: "lab.example"
dns_wildcard_ipv4: "{{ aetherion_lan_ip }}"
dns_manage_resolver: false
```

Remplace les adresses, le domaine et l’interface par tes valeurs. Choisis au moins un serveur amont joignable qui ne renvoie pas les requêtes vers Nexus. Les deux options de gestion sont désactivées dans les [valeurs par défaut](../../roles/dns/defaults/main.yml).

Si tu appliques le bloc LAN complet, définis les comptes et leurs clés dans `users_accounts` pour que le rôle `users` les configure. Avant d’activer `ssh_hardening_enabled`, vérifie l’accès par clé dans une deuxième session et ajoute le compte de connexion à `ssh_allowed_users`.

## 2. Vérifier la cible et les prérequis

Depuis la racine du dépôt, ces commandes restent locales.

```bash
ansible-inventory --graph
ansible-playbook playbooks/configure.yml --syntax-check
ansible-playbook playbooks/configure.yml --limit nexus --list-hosts
```

Attends zéro hôte pour `vps` et un seul pour `lan`. Sur Nexus, vérifie l’adresse de l’interface et les services qui utilisent déjà le port 53.

```bash
ip -br address
sudo ss -lntup 'sport = :53'
nmcli -f DEVICE,STATE,CONNECTION device status
```

La commande `nmcli` est nécessaire si le rôle doit modifier le résolveur. Vérifie que le profil de l’interface LAN est actif et géré par NetworkManager. Pour les clients du LAN, vérifie aussi l’accès à Nexus sur le port 53 en UDP et TCP. Le bloc `lan` de ce playbook ne lance pas le rôle UFW.

Les commandes suivantes utilisent `--ask-vault-pass` pour déchiffrer les secrets de Nexus. Si l’hôte n’utilise aucun secret Vault, omets cette option. Si sudo demande un mot de passe que l’inventaire ne fournit pas, ajoute `--ask-become-pass`.

## 3. Tester le serveur avant de changer le résolveur

Pour une première installation, garde le résolveur actuel pendant la mise en service de dnsmasq. La surcharge `-e` ci-dessous ne vaut que pour la commande en cours. Commence par la simulation, puis applique après avoir examiné le résultat.

```bash
ansible-playbook playbooks/configure.yml --limit nexus --tags dns --ask-vault-pass --check -e '{"dns_manage_resolver":false}'
ansible-playbook playbooks/configure.yml --limit nexus --tags dns --ask-vault-pass -e '{"dns_manage_resolver":false}'
```

La simulation ignore les tâches de configuration si elle prévoit l’installation de dnsmasq. En exécution réelle, le rôle évite le démarrage automatique pendant l’installation, valide le fragment avant copie et notifie un redémarrage en fin de play si le fichier change.

Le [modèle](../../roles/dns/templates/dnsmasq.conf.j2) fait écouter dnsmasq sur `dns_listen_address` et fait pointer les noms du domaine local vers `dns_wildcard_ipv4`. Les requêtes pour les autres domaines sont transmises aux serveurs de `dns_upstream_servers` sans lire les serveurs de `/etc/resolv.conf`. Le modèle désactive le service DHCP sur l’interface LAN.

Sur Nexus, vérifie le service puis interroge directement son adresse, en adaptant les exemples. `dig` est fourni par `bind9-dnsutils` dans le rôle `common`. Le tag `dns` seul ne l’installe pas.

```bash
sudo systemctl is-active dnsmasq
sudo journalctl -u dnsmasq -n 40 --no-pager
dig @192.0.2.3 portail.lab.example A +short
dig @192.0.2.3 portail.lab.example A +tcp +short
dig @192.0.2.3 example.org A +short
```

Les deux premières requêtes DNS doivent retourner l’adresse d’Aetherion. La troisième vérifie la résolution externe. Refais les essais depuis un autre poste du LAN pour contrôler l’accès réseau.

## 4. Faire utiliser dnsmasq à Nexus

Après les tests directs, active `dns_manage_resolver: true` dans les variables de l’hôte. Conserve une copie des réglages DNS actuels du profil avant de les modifier.

```bash
ansible-playbook playbooks/configure.yml --limit nexus --tags dns --ask-vault-pass --check
ansible-playbook playbooks/configure.yml --limit nexus --tags dns --ask-vault-pass
```

Les [tâches NetworkManager](../../roles/dns/tasks/resolver.yml) lisent le profil actif avec `nmcli`. Si au moins un des quatre paramètres DNS diffère de la valeur attendue, elles remplacent les DNS IPv4 par l’adresse de Nexus, vident la liste DNS IPv6 et ignorent les DNS automatiques des deux familles. Elles réappliquent ensuite le profil avec `nmcli device reapply`. La connectivité IPv6 elle-même reste configurée.

Sur Nexus, teste cette fois la résolution sans préciser de serveur.

```bash
nmcli -f IP4.DNS,IP6.DNS device show enp1s0
getent ahostsv4 portail.lab.example
getent ahostsv4 example.org
```

Si `dig @adresse` fonctionne mais que `getent` échoue, examine le profil actif et `/etc/resolv.conf`. Repasser `dns_manage_resolver` à `false` suspend la gestion du profil sans restaurer ses anciennes valeurs. Les autres clients du LAN doivent sélectionner Nexus dans leur propre configuration ou via leur serveur DHCP.
