# Déployer la page de préparation ou de maintenance des Gardiens d’Elpis

Le [playbook de maintenance](../../playbooks/maintenance.yml) déploie Nginx derrière Traefik pour `gardiens-elpis.fr` et `www.gardiens-elpis.fr`. Le routeur a une **priorité de 1**. Une route applicative de priorité supérieure continue donc de servir les requêtes correspondantes.

Le mode par défaut est `preparation` (HTTP 200 à la racine). Le mode `maintenance` (HTTP 503) doit être demandé explicitement. Les deux modes conservent le même routeur de priorité 1.

Le déploiement ne force pas la mise en maintenance d’un site actif. Si une route prioritaire existe encore et que son application tombe en panne, cette configuration ne redirige pas automatiquement ses erreurs vers Nginx.

## 1. Vérifier les prérequis

- [Docker et Compose](docker.md) doivent fonctionner sur le VPS. La collection `community.docker` fournit le module `docker_compose_v2` utilisé par Ansible.
- [Traefik](traefik.md) doit disposer du réseau externe `proxy`, du point d’entrée `websecure` et du résolveur ACME `cloudflare`. Vérifie que le port 443 est publié sur l’adresse attendue.
- Le routeur utilise `cloudflare-aop-elpis@file`. La politique `cloudflare-aop-elpis` doit exister dans les options TLS de Traefik. Le suffixe `@file` indique que le fournisseur de fichiers la définit.
- Les domaines, le réseau et la politique sont écrits directement dans [compose.yml](../../services/maintenance/compose.yml). Changer uniquement les variables Traefik de l’inventaire ne les adapte pas.

## 2. Repérer le fichier à modifier

| Fichier | Utilisation |
| --- | --- |
| [maintenance.html](../../services/maintenance/maintenance.html) | Texte et apparence de la page. |
| [default.conf](../../services/maintenance/default.conf) | Mode préparation : HTTP 200 pour la page et la bannière, HTTP 404 ailleurs. |
| [unavailable.conf](../../services/maintenance/unavailable.conf) | Mode maintenance : HTTP 503 et `Retry-After: 3600`. |
| [og-banner.jpg](../../services/maintenance/og-banner.jpg) | Bannière Open Graph (1200 × 630), accessible au chemin `/og-banner.jpg`. |
| [compose.yml](../../services/maintenance/compose.yml) | Image Nginx, montages en lecture seule et règles de routage Traefik. |

Le conteneur utilise un système de fichiers en lecture seule avec un espace temporaire dans `/tmp`. Traefik le contacte directement sur le réseau Docker. Le port 8080 reste interne.

## 3. Simuler puis appliquer

Depuis la racine du dépôt, commence par les contrôles locaux.

```bash
docker compose -f services/maintenance/compose.yml config --quiet
ansible-playbook playbooks/maintenance.yml --syntax-check
ansible-playbook playbooks/maintenance.yml --limit vps01 --list-hosts
```

Le playbook cible le groupe `vps` sans condition d’activation par hôte. Garde `--limit` pour sélectionner uniquement la machine prévue. La commande suivante contacte cette cible en simulation.

```bash
ansible-playbook playbooks/maintenance.yml --limit vps01 --check --ask-vault-pass
```

Lors du premier passage, la copie simulée ne crée pas le fichier Compose sur le serveur. La tâche de démarrage est alors ignorée. Pour appliquer après vérification, exécute la commande suivante.

```bash
ansible-playbook playbooks/maintenance.yml --limit vps01 --ask-vault-pass
```

Pour une maintenance réelle après l’ouverture du portail, sélectionner explicitement le mode :

```bash
ansible-playbook playbooks/maintenance.yml --limit vps01 --ask-vault-pass -e maintenance_mode=maintenance
```

Pour revenir à la page de préparation, rejouer le playbook avec `-e maintenance_mode=preparation` (mode par défaut). Le changement du fichier Nginx monté est détecté par Compose. Pour un lancement manuel de Compose, la variable `MAINTENANCE_NGINX_CONFIG` sélectionne le fichier (`default.conf` ou `unavailable.conf`).

Ansible copie le contenu de `services/maintenance/` vers `/etc/labspace/compose/maintenance`. Si la copie signale un changement, le module recrée le conteneur pour prendre en compte les fichiers montés. Sinon, Compose décide si une recréation est nécessaire. Avec `pull: missing`, une image déjà présente n’est pas systématiquement actualisée.

## 4. Vérifier le résultat

Sur le VPS, examine le service et ses derniers messages.

```bash
sudo docker compose -f /etc/labspace/compose/maintenance/compose.yml ps
sudo docker logs --tail 30 elpis-maintenance
```

Depuis ton poste, vérifie les deux noms publics si la page de maintenance doit répondre.

```bash
curl -sS -D - -o /dev/null https://gardiens-elpis.fr/
curl -sS -D - -o /dev/null https://www.gardiens-elpis.fr/
```

En mode préparation, la racine doit renvoyer **HTTP 200** avec `Cache-Control: no-store`, sans en-tête `Retry-After`. La bannière doit également renvoyer 200 avec un contenu JPEG :

```bash
curl -sS -D - -o /dev/null -A "Discordbot/2.0" https://gardiens-elpis.fr/
curl -sS -D - -o /dev/null https://gardiens-elpis.fr/og-banner.jpg
```

En mode maintenance, la racine doit renvoyer **HTTP 503**, `Cache-Control: no-store` et `Retry-After: 3600`. La bannière reste accessible. Ouvre aussi la page dans un navigateur pour vérifier que le contenu attendu s’affiche. Un autre composant peut lui aussi produire une erreur 503.

Si une sonde Traefik existe sur le même domaine, son chemin `/ping` peut répondre `200 OK` pendant que la racine renvoie `200` ou `503` selon le mode sélectionné. Les deux routes ont des fonctions différentes.

## 5. Remettre le site en service

Une fois le routeur applicatif plus prioritaire en place, vérifie que les deux domaines servent de nouveau le site. Tu peux conserver la page en secours. Pour arrêter uniquement ce projet après vérification, lance sur le VPS la commande suivante.

```bash
sudo docker compose -f /etc/labspace/compose/maintenance/compose.yml stop
```

Le prochain passage réel du playbook de maintenance demandera de nouveau le démarrage du service.
