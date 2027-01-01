# Déployer Traefik et configurer HTTPS

Traefik reçoit les requêtes HTTP et HTTPS et les dirige vers les services configurés. Le projet utilise deux playbooks distincts. [configure.yml](../../playbooks/configure.yml) prépare Docker et son filtrage. [traefik.yml](../../playbooks/traefik.yml) déploie le reverse proxy sur les hôtes du groupe `vps` où `traefik_manage` vaut `true`.

## 1. Vérifier les prérequis

Depuis la racine du dépôt, vérifie la présence de `community.docker` 5.4.1 et la sélection de l’hôte.

```bash
ansible-galaxy collection list community.docker
ansible-playbook playbooks/traefik.yml --syntax-check
ansible-playbook playbooks/traefik.yml --limit vps01 --list-hosts
```

Si la collection manque, lance `ansible-galaxy collection install -r requirements.yml`. Sur le VPS, [Docker et Compose](docker.md) doivent déjà fonctionner. Le rôle les contrôle même pendant une simulation. Il installe ensuite `python3-requests` pour les modules réseau.

## 2. Comprendre les adresses avant de publier les ports

Voici un exemple pour un **nouvel hôte de test** dans `host_vars/<alias>.yml` à côté de [l’inventaire sélectionné](inventaire.md#gestion-des-inventaires-privés-avec-git-worktrees). Sur un hôte déjà en service, examine les valeurs existantes avant de changer les adresses ou ACME.

```yaml
traefik_manage: true
traefik_publish_ports: [443]
traefik_bind_ipv4_addresses:
  - "127.0.0.1"
traefik_proxy_ipv4: "172.30.0.10"
traefik_acme_enabled: false
```

| Paramètre | Rôle |
| --- | --- |
| `traefik_bind_ipv4_addresses` | Adresses du VPS sur lesquelles Compose publie les ports de `traefik_publish_ports`. La boucle locale limite les essais au VPS. |
| `traefik_proxy_ipv4` | Adresse fixe du conteneur sur le réseau Docker `proxy`. Elle sert aussi de destination après traduction dans les exceptions Docker. |
| `traefik_forwarded_headers_trusted_ips` | Adresses des proxys auxquels Traefik fait confiance pour les en-têtes transférés. Ce réglage ne crée aucune règle réseau. |

Par défaut, seul le port 443 est publié. Pour ajouter HTTP, définis `traefik_publish_ports: [80, 443]` avec des entiers. Le modèle active alors le point d’entrée `web`. La redirection HTTP vers HTTPS reste à configurer séparément.

Le [rôle réseau](../../roles/traefik/tasks/network.yml) réserve par défaut la plage dynamique `172.30.0.128/25` dans le réseau `172.30.0.0/24`. L’adresse fixe `172.30.0.10` reste en dehors de cette plage. Si un réseau `proxy` existe avec des paramètres différents, le rôle s’arrête. Examine alors `sudo docker network inspect proxy` et les conteneurs connectés avant de planifier une migration.

Le [projet Compose](../../roles/traefik/templates/compose.yml.j2) utilise aussi un réseau interne `docker-api`. Seul le service `socket-proxy` monte le socket Docker. Traefik interroge ce service et laisse les conteneurs hors publication par défaut avec `exposedByDefault: false`.

Pour une publication derrière Cloudflare, vérifie séparément les adresses d’écoute, les sources admises par les [exceptions IPv4 Docker](docker.md#autoriser-un-flux-ipv4-vers-traefik) et les proxys de confiance. Applique les changements de filtrage via le rôle Docker avant la publication. Le playbook Traefik ne les installe pas.

## 3. Préparer les certificats avec Cloudflare

Cette étape est facultative. Le résolveur ACME utilise un défi DNS. Pour un premier essai, remplace les noms d’exemple par ceux d’une zone dont tu gères le DNS chez Cloudflare.

```yaml
traefik_acme_enabled: true
traefik_acme_environment: staging
traefik_acme_email: admin@example.org
traefik_acme_probe_enabled: true
traefik_acme_probes:
  test-web:
    domain: test.example.org
    tls_option: ""
    certificate_domains:
      - main: example.org
        sans:
          - "*.example.org"
```

Crée le bloc Vault sur le poste de contrôle si le jeton n’existe pas encore.

```bash
ansible-vault encrypt_string --ask-vault-pass --name vault_traefik_cloudflare_dns_token --prompt
```

Place le bloc chiffré dans les [variables privées de l’hôte](inventaire.md). Les [tâches ACME](../../roles/traefik/tasks/acme.yml) écrivent le jeton déchiffré sur la cible dans un fichier réservé à root, en mode `0600`. Compose le monte comme secret. Évite de partager ce fichier ou le contenu des fichiers ACME.

Le [modèle des sondes](../../roles/traefik/templates/acme-probe.yml.j2) crée un routeur HTTPS par entrée de `traefik_acme_probes`. Le nom de la clé identifie le routeur. Chaque routeur associe son domaine au chemin `/ping` et utilise le résolveur Cloudflare. La liste facultative `certificate_domains` appartient désormais à chaque sonde. Si tu migres une ancienne configuration, remplace `traefik_acme_probe_domain` et `traefik_acme_certificate_domains` par cette structure.

Après validation, utilise `production` pour demander les certificats de production. Les environnements utilisent respectivement `acme-staging.json` et `acme.json`. Désactiver les sondes retire leurs routeurs et leurs contrôles. Les routeurs applicatifs doivent alors déclarer leurs propres demandes de certificats.

### Authentifier Cloudflare auprès du VPS

Avec **Authenticated Origin Pulls (AOP)**, Traefik exige un certificat client sur les routeurs associés à une politique. Le certificat serveur obtenu par ACME permet au client de vérifier le serveur. Le certificat client présenté par Cloudflare permet au serveur de vérifier son interlocuteur.

L’exemple précédent avec `tls_option: ""` convient uniquement si aucune politique AOP n’est déclarée. Pour le [service de maintenance](maintenance.md), voici un exemple à intégrer aux variables existantes. Conserve les autres politiques et sondes de l’hôte.

```yaml
traefik_aop_policies:
  cloudflare-aop-elpis:
    zone: gardiens-elpis.fr
    ca_file: aop/gardiens-elpis.fr-ca.crt

traefik_acme_probes:
  elpis:
    domain: gardiens-elpis.fr
    tls_option: cloudflare-aop-elpis
    certificate_domains:
      - main: gardiens-elpis.fr
        sans: ["*.gardiens-elpis.fr"]
```

Le [précontrôle](../../roles/traefik/tasks/preflight.yml) attend un nom de politique en minuscules, chiffres et tirets, sans tiret initial. Le nom `default` est réservé. OpenSSL lit le certificat public sous [files/aop](../../roles/traefik/files/aop) sur le poste Ansible, même en simulation. Il vérifie l’expiration et la présence de `CA:TRUE`. Le [modèle TLS](../../roles/traefik/templates/tls.yml.j2) intègre ensuite le certificat à l’option nommée. Le champ `zone` identifie la politique dans les contrôles. C’est la référence `tls_option` du routeur qui applique la politique.

Vérifie que Cloudflare présente un certificat client correspondant à cette autorité avant d’activer la politique. Le rôle ne configure pas ce réglage chez Cloudflare. Le jeton utilisé pour le défi DNS ne remplace pas ce certificat.

## 4. Simuler puis déployer

```bash
ansible-playbook playbooks/traefik.yml --limit vps01 --check --ask-vault-pass
```

Lors du premier passage, les dépendances Python et les répertoires peuvent manquer sur disque. Les tâches qui en dépendent sont alors ignorées. La simulation ne vérifie ni les droits DNS du jeton ni l’émission effective d’un certificat.

Après avoir vérifié la cible et les changements proposés, lance le déploiement réel.

```bash
ansible-playbook playbooks/traefik.yml --limit vps01 --ask-vault-pass
```

Le rôle vérifie le fichier Compose temporaire avec `docker compose config --quiet`. L’[unité systemd](../../roles/traefik/templates/labspace-proxy.service.j2) démarre le projet avec `docker compose up -d --wait`. Elle peut apparaître comme `active (exited)` car elle utilise `Type=oneshot` et `RemainAfterExit=yes`.

| Modification | Action prévue |
| --- | --- |
| Unité systemd, configuration statique, fichier Compose ou jeton | Redémarrage de `labspace-proxy.service` |
| Fichier TLS ou routeur de sonde | Relecture du dossier dynamique surveillé par Traefik |
| `traefik_manage: false` | Les prochaines exécutions ignorent le rôle. Les services existants restent en place. |

## 5. Contrôler le résultat sur le VPS

```bash
sudo systemctl status labspace-proxy.service --no-pager
sudo docker compose -f /etc/labspace/compose/01-traefik/compose.yml ps
sudo docker exec traefik traefik healthcheck
sudo docker logs --tail 50 traefik
```

Le contrôle interne vérifie le processus. Pour tester la sonde HTTPS, utilise son vrai nom de domaine et une adresse d’écoute du VPS. Avec la configuration locale de l’exemple, cette commande affiche le sujet, l’émetteur et les dates du certificat présenté.

```bash
openssl s_client -connect 127.0.0.1:443 -servername test.example.org </dev/null 2>/dev/null | openssl x509 -noout -subject -issuer -dates
```

En production, pour une sonde **sans AOP**, cette requête locale doit renvoyer `OK`. Adapte le nom à la sonde choisie.

```bash
curl --resolve test.example.org:443:127.0.0.1 https://test.example.org/ping
```

### Comprendre les validations automatiques

Avec `traefik_validate: true` par défaut, les [contrôles après déploiement](../../roles/traefik/tasks/validation.yml) vérifient systemd, l’état `healthy` du conteneur, son IP et les associations exactes des ports et adresses Docker. Ils sont ignorés en simulation. Deux contrôles supplémentaires concernent les sondes ACME actives en production.

| Origine du test | Condition | Résultat attendu |
| --- | --- | --- |
| VPS, accès direct sur `127.0.0.1` | L’adresse est publiée et la sonde utilise une politique AOP | Le client sans certificat est refusé avec le message `certificate required`. Une erreur de connexion seule échoue au contrôle. |
| Poste Ansible, URL publique du domaine | `traefik_validate_public_probes: true` | HTTPS valide, statut 200 sans redirection et contenu `OK` après suppression des espaces autour de la réponse. |

Le contrôle public est désactivé par défaut. Pour une sonde AOP, vérifie que le DNS public passe bien par le proxy autorisé. Un refus direct et une réponse publique réussie sont alors les deux résultats recherchés.

### Lire les journaux d’accès

Le [modèle statique](../../roles/traefik/templates/traefik.yml.j2) crée le bloc `accessLog` si `traefik_access_log_enabled` est actif. Les [valeurs par défaut](../../roles/traefik/defaults/main.yml) choisissent JSON et incluent les requêtes internes. Pour les exclure, règle `traefik_access_log_internal` sur `false`.

Le modèle écarte le nom d’utilisateur client, les paramètres de requête et les en-têtes sauf ceux explicitement conservés dans `traefik_access_log_headers`. Par défaut, `Cf-Ray` permet de rapprocher une requête des événements Cloudflare et `Cf-Connecting-Ip` peut contenir l’adresse IP du visiteur. Masque les données personnelles avant de partager un extrait.
