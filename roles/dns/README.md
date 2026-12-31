# DNS local avec dnsmasq

Le rôle `dns` est appelé dans le bloc `lan` de [configure.yml](../../playbooks/configure.yml). Il demande un système de la famille Debian. Les [options](defaults/main.yml) sont désactivées par défaut.

- `dns_manage` active la configuration du serveur et conditionne tout le rôle.
- `dns_manage_resolver` configure en complément le profil NetworkManager actif sur le serveur DNS.

Le rôle [installe et configure dnsmasq](tasks/main.yml), puis [ajuste le résolveur](tasks/resolver.yml) si demandé. Le [handler](handlers/main.yml) redémarre le service lorsque le fragment de configuration change.

Consulte le [guide Nexus](../../docs/howto/nexus-dns.md) pour préparer l’inventaire, isoler la cible et tester la résolution locale et externe.
