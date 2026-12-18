# backend

Helm chart pre REST API aplikacie TaskList. Vytvori Deployment a Service typu ClusterIP, takze backend nie je dostupny zvonku klastra.

`MONGO_URL` sa nacita zo Secretu, ktory vytvara chart `mongodb`. V tomto charte ani v gite heslo nie je.

## Instalacia

```bash
helm upgrade --install tasklist-backend ./charts/backend -n tasklist \
  --set image.tag=1.0.0 --set appVersion=1.0.0
```

## Premenne

| Premenna | Default | Popis |
|---|---|---|
| `replicaCount` | `2` | pocet podov |
| `appVersion` | appVersion z Chart.yaml | hodnota `APP_VERSION` v paticke |
| `image.repository` | `v1adis/tasklist-backend` | image backendu |
| `image.tag` | appVersion z Chart.yaml | tag image, `latest` nie je povoleny |
| `image.pullPolicy` | `IfNotPresent` | pull policy |
| `service.port` | `8080` | port service |
| `mongo.database` | `todos` | nazov databazy (`MONGO_DB`) |
| `mongo.secretName` | `tasklist-mongodb` | Secret s connection stringom |
| `mongo.secretKey` | `MONGO_URL` | kluc v Secrete |
| `resources` | pozri values.yaml | requests a limits |

`INSTANCE_NAME` sa plni nazvom podu.
