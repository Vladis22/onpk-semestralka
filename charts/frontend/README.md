# frontend

Helm chart pre webove rozhranie aplikacie TaskList. Vytvori Deployment a Service. Typ Service sa nastavuje vo values, takze ten isty chart ide do minikube, na EC2 aj do EKS.

## Instalacia

```bash
helm upgrade --install tasklist-frontend ./charts/frontend -n tasklist \
  --set image.tag=1.0.0 --set appVersion=1.0.0
```

V EKS:

```bash
helm upgrade --install tasklist-frontend ./charts/frontend -n tasklist \
  --set service.type=LoadBalancer --set service.port=80 --set service.nodePort=null \
  --set service.annotations."service\.beta\.kubernetes\.io/aws-load-balancer-type"=nlb
```

## Premenne

| Premenna | Default | Popis |
|---|---|---|
| `replicaCount` | `2` | pocet podov |
| `appVersion` | appVersion z Chart.yaml | hodnota `APP_VERSION` v paticke |
| `image.repository` | `v1adis/tasklist-frontend` | image frontendu |
| `image.tag` | appVersion z Chart.yaml | tag image, `latest` nie je povoleny |
| `image.pullPolicy` | `IfNotPresent` | pull policy |
| `backendUrl` | `http://tasklist-backend:8080` | `BACKEND_URL`, adresa backend service |
| `service.type` | `NodePort` | `ClusterIP`, `NodePort` alebo `LoadBalancer` |
| `service.port` | `3000` | port service |
| `service.nodePort` | `30080` | pevny NodePort (30000 az 32767) |
| `service.annotations` | `{}` | anotacie service, napr. pre NLB v EKS |
| `resources` | pozri values.yaml | requests a limits |
