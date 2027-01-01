# Relier le VPS au réseau local avec WireGuard

Le projet sépare la création du tunnel et la route de retour. Commence par identifier où lancer chaque playbook.

| Playbook | Cible dans l’inventaire actuel | Effet |
| --- | --- | --- |
| [configure.yml](../../playbooks/configure.yml) | Groupes `vps` et `lan` | Configure le socle du VPS et, sur le LAN, les prérequis communs, les comptes, SSH, la [journalisation](nexus-journald.md) et le [DNS](nexus-dns.md). Le tunnel se gère avec `wireguard.yml`. |
| [wireguard.yml](../../playbooks/wireguard.yml) | Groupe `wireguard` contenant `vps01` et `nexus` | Configure UFW puis WireGuard sur les deux pairs. |
| [wireguard-return.yml](../../playbooks/wireguard-return.yml) | `localhost` sur `aetherion` | Ajoute la route de retour sur la machine qui lance Ansible. |

Pour une requête web, le trafic part de `vps01`, traverse le tunnel jusqu’à `nexus`, puis rejoint `aetherion` sur le réseau local. Pour répondre à l’adresse du VPS dans le tunnel, `aetherion` doit savoir que le prochain saut est `nexus`. C’est le rôle de la route de retour.

## 1. Préparer les collections et les groupes

Depuis la racine du dépôt, vérifie les collections installées.

```bash
ansible-galaxy collection list community.general
ansible-galaxy collection list ansible.posix
```

[requirements.yml](../../requirements.yml) fournit `community.general` et `community.docker`. Si tu as déjà suivi le guide de première exécution, ajoute la collection du module `ansible.posix.sysctl` avec `ansible-galaxy collection install ansible.posix:2.2.2`. Pour installer les trois collections depuis Git, utilise `ansible-galaxy collection install -r requirements-git.yml`.

Après un nouveau clonage, le [modèle d’inventaire](../../inventories/production/hosts.example.yml) contient seulement le groupe `vps`. Dans ton inventaire privé, ajoute ce bloc sous `all.children`, au même niveau que `vps`. Adapte l’adresse et le compte d’exemple.

```yaml
wireguard:
  hosts:
    vps01: {}
    nexus:
      ansible_host: 192.0.2.20
      ansible_user: admin
```

Ansible reconnaît le même alias `vps01` dans les deux groupes. Il réutilise donc ses paramètres SSH. La variable `hostvars['vps01'].wireguard_public_key` permet à `nexus` de lire la clé publique du VPS. Même avec `--limit nexus`, garde les deux hôtes dans l’inventaire pour que cette référence fonctionne.

## 2. Décrire les deux extrémités

Dans `inventories/production/host_vars/`, chaque hôte a son fichier. Consulte les [valeurs par défaut](../../roles/wireguard/defaults/main.yml) et le [modèle de configuration](../../roles/wireguard/templates/wireguard.conf.j2) pour suivre la transformation du YAML en fichier WireGuard.

| Variable | Utilisation |
| --- | --- |
| `wireguard_address` | Adresse propre à l’hôte dans le tunnel, avec son préfixe. |
| `wireguard_public_key` | Clé publique de cet hôte, utilisée par le pair distant. |
| `vault_wireguard_private_key` | Clé privée de cet hôte, à chiffrer avec Vault. |
| `wireguard_listen_port` | Port UDP fixe sur le VPS. Avec `null`, le modèle omet `ListenPort`. |
| `wireguard_endpoint` | Adresse et port publiés par le VPS, repris dans le champ `endpoint` du pair sur `nexus`. |
| `wireguard_peers` | Liste des pairs. Chaque entrée comporte une clé publique distante et les préfixes `allowed_ips` associés. |
| `wireguard_gateway_enabled` | Active le transfert IPv4 sur la passerelle. Repasser à `false` ignore la tâche et laisse le réglage existant en place. |

Pour ajouter une clé privée existante, saisis-la à l’invite de cette commande puis copie le bloc chiffré dans le fichier de l’hôte concerné. Conserve les clés déjà configurées.

```bash
ansible-vault encrypt_string --ask-vault-pass --name vault_wireguard_private_key --prompt
```

Le [rôle](../../roles/wireguard/tasks/main.yml) vérifie la longueur de la clé privée puis, si `wg` est disponible, compare la clé publique calculée à celle de l’inventaire. Il masque les différences du fichier contenant la clé privée. Une modification du fichier entraîne un redémarrage de l’instance `wg-quick`, avec une possible interruption du tunnel.

## 3. Distinguer les règles UFW

Lorsque `firewall_manage` est actif, le [rôle firewall](../../roles/firewall/tasks/rules.yml) applique trois types d’autorisations.

- **SSH** utilise `firewall_ssh_from_ip` pour la source et `firewall_ssh_to_ip` pour l’adresse locale visée. Vérifie que ta connexion d’administration reste couverte.
- **Services locaux** dans `firewall_extra_rules` concernent les paquets reçus par la machine elle-même, par exemple le port UDP du tunnel sur le VPS ou DNS sur la passerelle.
- **Trafic relayé** dans `firewall_routed_rules` concerne les paquets qui traversent la passerelle. Chaque règle précise `interface_in`, `interface_out`, `from_ip`, `to_ip` et `port`. Le protocole par défaut est TCP.

Le [transfert IPv4](../../roles/wireguard/tasks/gateway.yml) et les règles de transit UFW sont complémentaires. Le rôle ajoute des autorisations sans supprimer explicitement les anciennes. Après avoir restreint une adresse, vérifie les règles effectives avec `sudo ufw status numbered` sur l’hôte concerné.

## 4. Vérifier puis configurer le tunnel

Les deux premières commandes restent locales. La troisième contacte les pairs en simulation.

```bash
ansible-playbook playbooks/wireguard.yml --list-hosts
ansible-playbook playbooks/wireguard.yml --list-tasks --tags wireguard
ansible-playbook playbooks/wireguard.yml --check --ask-vault-pass
```

Le tag `wireguard` inclut aussi le rôle `firewall`. Si les outils ou le dossier de configuration sont encore absents, la simulation peut ignorer la vérification des clés, le déploiement du fichier ou le démarrage du service. Elle ne confirme pas que les pairs communiquent.

Une fois la sélection et les règles vérifiées, garde un accès SSH indépendant du tunnel pour l’exécution réelle.

```bash
ansible-playbook playbooks/wireguard.yml --ask-vault-pass
```

Sur chaque pair, vérifie `sudo wg show` après un échange de trafic. Cherche un échange de clés récent et des compteurs de réception et d’envoi qui progressent. Sur la passerelle, `sysctl net.ipv4.ip_forward` doit indiquer `1`.

## 5. Préparer la réponse depuis aetherion

**Exécute cette étape depuis la racine du dépôt sur aetherion.** Le playbook utilise `connection: local` et sudo. Il contrôle le nom de la machine et la présence de l’interface avant de modifier le réseau. Vérifie dans le playbook que la destination `/32`, la passerelle et l’interface correspondent à la machine.

```bash
ansible-playbook playbooks/wireguard-return.yml --check --ask-become-pass
```

Une route exacte différente ou plusieurs routes pour cette destination provoquent un arrêt. Si la route attendue existe déjà, Ansible peut encore proposer de créer son fichier Netplan pour la rendre persistante.

Pour appliquer la route après vérification, lance la commande suivante sur cette même machine.

```bash
ansible-playbook playbooks/wireguard-return.yml --ask-become-pass
```

Le playbook écrit le fichier Netplan puis exécute `netplan generate` si le fichier a changé. Il ajoute séparément la route active manquante avec `ip route add`. La simulation ne valide pas le fichier avec Netplan. Si la génération échoue, examine le fichier écrit et sa sauvegarde avant de relancer. Sur la machine locale, vérifie la route choisie avec `ip -4 route get 192.168.77.1`, en adaptant l’adresse si tu as modifié `return_destination`.
