# mongodb

Helm chart pre MongoDB z oficialneho image `mongo:7`. Chart vytvori Deployment, Service typu ClusterIP a Secret s prihlasovacimi udajmi. Data su v `emptyDir`.

## Instalacia

```bash
helm upgrade --install tasklist-mongodb ./charts/mongodb -n tasklist --create-namespace \
  --set auth.password=<heslo>
```

Heslo sa do gitu nedava, zadava sa pri nasadeni. Pouzivaj iba pismena a cisla, lebo heslo ide aj do connection stringu.

## Premenne

| Premenna | Default | Popis |
|---|---|---|
| `image.repository` | `mongo` | image databazy |
| `image.tag` | `7` | verzia image |
| `image.pullPolicy` | `IfNotPresent` | pull policy |
| `auth.username` | `root` | meno root pouzivatela |
| `auth.password` | `""` | heslo, povinne |
| `service.port` | `27017` | port service |
| `resources` | pozri values.yaml | requests a limits |

## Vystup

Secret s nazvom releasu (napr. `tasklist-mongodb`) obsahuje kluce `MONGO_INITDB_ROOT_USERNAME`, `MONGO_INITDB_ROOT_PASSWORD` a `MONGO_URL`. Kluc `MONGO_URL` pouziva backend.
