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

Voici un exemple pour un **nouvel hôte de test** dans `inventories/production/host_vars/<alias>.yml`. Sur un hôte déjà en service, examine les valeurs existantes avant de changer les adresses ou ACME.

```yaml
traefik_manage: true
traefik_bind_ipv4_addresses:
  - "127.0.0.1"
traefik_proxy_ipv4: "172.30.0.10"
traefik_acme_enabled: false
```

| Paramètre | Rôle |
| --- | --- |
| `traefik_bind_ipv4_addresses` | Adresses du VPS sur lesquelles Compose publie les ports TCP 80 et 443. La boucle locale limite les essais au VPS. |
| `traefik_proxy_ipv4` | Adresse fixe du conteneur sur le réseau Docker `proxy`. Elle sert aussi de destination après traduction dans les exceptions Docker. |
| `traefik_forwarded_headers_trusted_ips` | Adresses des proxys auxquels Traefik fait confiance pour les en-têtes transférés. Ce réglage ne crée aucune règle réseau. |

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
traefik_acme_probe_domain: test.example.org
traefik_acme_certificate_domains:
  - main: example.org
    sans:
      - "*.example.org"
```

Crée le bloc Vault sur le poste de contrôle si le jeton n’existe pas encore.

```bash
ansible-vault encrypt_string --ask-vault-pass --name vault_traefik_cloudflare_dns_token --prompt
```

Place le bloc chiffré dans les [variables privées de l’hôte](inventaire.md). Les [tâches ACME](../../roles/traefik/tasks/acme.yml) écrivent le jeton déchiffré sur la cible dans un fichier réservé à root, en mode `0600`. Compose le monte comme secret. Évite de partager ce fichier ou le contenu des fichiers ACME.

La [sonde](../../roles/traefik/templates/acme-probe.yml.j2) associe le nom demandé au chemin HTTPS `/ping` et utilise le résolveur Cloudflare. La liste des domaines est consommée par cette sonde. Si elle est désactivée, le modèle produit `http: {}`. Pour demander un certificat sans la sonde, il faut un autre routeur utilisant le résolveur.

Après validation de l’essai, utilise `production` pour demander les certificats de production. Les environnements utilisent respectivement `acme-staging.json` et `acme.json`. Désactive la sonde temporaire une fois les routeurs applicatifs configurés et vérifiés.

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

En production, vérifie aussi la réponse HTTP avec validation du certificat.

```bash
curl --resolve test.example.org:443:127.0.0.1 https://test.example.org/ping
```

### Lire les journaux d’accès

Le [modèle statique](../../roles/traefik/templates/traefik.yml.j2) crée le bloc `accessLog` si `traefik_access_log_enabled` est actif. Les [valeurs par défaut](../../roles/traefik/defaults/main.yml) choisissent JSON et incluent les requêtes internes. Pour les exclure, règle `traefik_access_log_internal` sur `false`.

Le modèle écarte le nom d’utilisateur client, les paramètres de requête et les en-têtes sauf ceux explicitement conservés dans `traefik_access_log_headers`. Par défaut, `Cf-Ray` permet de rapprocher une requête des événements Cloudflare et `Cf-Connecting-Ip` peut contenir l’adresse IP du visiteur. Masque les données personnelles avant de partager un extrait.
