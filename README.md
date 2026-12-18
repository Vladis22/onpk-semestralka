# ONPK semestralka: TaskList

Finalne zadanie z predmetu ONPK 2026/2027. Aplikacia TaskList (frontend, backend, MongoDB) je zabalena do kontajnerov, nasadzuje sa Helm chartmi do Kubernetes, build a nasadenie robi Tekton pipeline a infrastruktura v AWS je v Terraforme.

Zdrojove kody aplikacie su z repozitara [plectrum-engineering/fri-uniza-onpk](https://github.com/plectrum-engineering/fri-uniza-onpk) a nemenil som ich.

## Struktura repozitara

```
backend/      zdrojove kody API, Dockerfile
frontend/     zdrojove kody webu, Dockerfile
charts/       Helm charty: frontend, backend, mongodb
tekton/       RBAC, pipeline a pipelinerun
terraform/    VPC, security group, EC2 s minikube
```

## Co treba mat nainstalovane

Docker, minikube, kubectl, helm, terraform, aws cli a git.

## 1. Kontajnerizacia

Image su na Docker Hube:

- [v1adis/tasklist-backend](https://hub.docker.com/r/v1adis/tasklist-backend)
- [v1adis/tasklist-frontend](https://hub.docker.com/r/v1adis/tasklist-frontend)

Oba Dockerfile su postavene rovnako:

- base image je oficialny `node:22-alpine`
- najprv sa kopiruje `package.json` a instaluju sa zavislosti, az potom zdrojaky, takze pri zmene kodu sa balicky neinstaluju znova
- `npm install --omit=dev` nainstaluje iba produkcne zavislosti
- kontajner bezi pod pouzivatelom `node`, nie pod rootom
- v image nie je ziadna konfiguracia, vsetko ide cez premenne prostredia
- `.dockerignore` vyhadzuje z build contextu `node_modules`, README a podobne

Tagy su podla semver (`1.0.0`, `1.0.1`), tag `latest` nepouzivam.

Build a push:

```bash
docker build -t v1adis/tasklist-backend:1.0.0 backend
docker build -t v1adis/tasklist-frontend:1.0.0 frontend
docker push v1adis/tasklist-backend:1.0.0
docker push v1adis/tasklist-frontend:1.0.0
```

Overenie bez databazy:

```bash
docker run -d --name backend -p 8080:8080 -e APP_VERSION=1.0.0 v1adis/tasklist-backend:1.0.0
curl http://localhost:8080/api/info
```

Vystup ma obsahovat `"version":"1.0.0"` a `"databaseConnected":false`.

```bash
docker run -d --name frontend -p 3000:3000 -e APP_VERSION=1.0.0 v1adis/tasklist-frontend:1.0.0
```

Na http://localhost:3000 sa stranka nacita, v paticke je verzia 1.0.0 a stavovy riadok hlasi, ze backend nie je dostupny.

## 2. Helm

Kazdy komponent ma vlastny chart v adresari `charts`. Popis premennych je v README kazdeho chartu:

- [charts/mongodb](charts/mongodb/README.md)
- [charts/backend](charts/backend/README.md)
- [charts/frontend](charts/frontend/README.md)

Co je v chartoch dolezite:

- typ Service frontendu je hodnota `service.type` vo values, v sablone nie je natvrdo
- backend ma Service typu ClusterIP, zvonku nie je dostupny
- `MONGO_URL` cita backend zo Secretu, ktory vytvara chart mongodb
- `INSTANCE_NAME` je nazov podu
- vsetky kontajnery maju resources requests a limits, liveness a readiness probe
- values su validovane cez `values.schema.json`
- vsetky objekty maju labely `app.kubernetes.io/*`

Nasadenie do minikube:

```bash
minikube start

helm upgrade --install tasklist-mongodb charts/mongodb -n tasklist --create-namespace \
  --set auth.password=$(openssl rand -hex 16)

helm upgrade --install tasklist-backend charts/backend -n tasklist
helm upgrade --install tasklist-frontend charts/frontend -n tasklist

minikube service tasklist-frontend -n tasklist
```

Heslo do databazy sa zadava iba pri prvej instalacii. Pri dalsom upgrade treba pouzit to iste heslo, inak sa backend nepripoji:

```bash
kubectl -n tasklist get secret tasklist-mongodb -o jsonpath='{.data.MONGO_INITDB_ROOT_PASSWORD}' | base64 -d
```

Overenie: stavovy riadok hlasi pripojenie, ulohu ide pridat, oznacit a vymazat. Po obnoveni stranky sa v paticke strieda nazov podu backendu, lebo bezia dve repliky.

Pocet replik sa da zmenit takto:

```bash
helm upgrade tasklist-backend charts/backend -n tasklist --set replicaCount=3
```

## 3. CI/CD

Pouzil som Tekton, lebo bezi priamo v klastri. Netreba riesit pristup ku klastru z internetu a pipeline je obycajny Kubernetes manifest.

Pipeline `tasklist-build-deploy` ma styri kroky:

1. `fetch-source` naklonuje tento repozitar (task `git-clone` z katalogu)
2. `build-backend` zostavi a pushne image backendu (task `buildah` z katalogu)
3. `build-frontend` zostavi a pushne image frontendu
4. `deploy` spravi `helm lint` a `helm upgrade --install` pre vsetky tri charty

Parameter `version` sa pouzije ako tag image aj ako `APP_VERSION`, takze v paticke je vidno, co naozaj bezi.

### Instalacia Tektonu

```bash
kubectl apply -f https://infra.tekton.dev/tekton-releases/pipeline/previous/v1.17.1/release.yaml
kubectl -n tekton-pipelines wait --for=condition=Ready pods --all --timeout=300s

kubectl apply -f https://raw.githubusercontent.com/tektoncd/catalog/main/task/git-clone/0.9/git-clone.yaml
kubectl apply -f https://raw.githubusercontent.com/tektoncd/catalog/main/task/buildah/0.9/buildah.yaml
```

### Secrety

Prihlasovacie udaje nie su v repozitari, vytvaraju sa rucne ako Kubernetes Secret.

Docker Hub (access token, nie heslo k uctu):

```bash
kubectl create secret docker-registry dockerhub-credentials \
  --docker-server=https://index.docker.io/v1/ \
  --docker-username=v1adis \
  --docker-password=<access-token>
```

Heslo do databazy:

```bash
kubectl create secret generic tasklist-db --from-literal=password=$(openssl rand -hex 16)
```

Ak uz MongoDB v klastri bezi, do Secretu `tasklist-db` treba dat jej aktualne heslo.

### Spustenie

```bash
kubectl apply -f tekton/01-rbac.yaml
kubectl apply -f tekton/02-pipeline.yaml
kubectl create -f tekton/03-pipelinerun.yaml
```

PipelineRun pouziva `generateName`, preto `kubectl create` a nie `apply`. Pred kazdym spustenim treba v `tekton/03-pipelinerun.yaml` zvysit hodnotu `version`.

Priebeh:

```bash
kubectl get pipelineruns
kubectl get taskruns
```

Pipeline bezi pod ServiceAccountom `pipeline-sa`. Ten ma pripojeny Secret `dockerhub-credentials` a cez ClusterRole ma prava na to, co potrebuje Helm. Kubeconfig sa nikde nepouziva.

### Overenie

1. v paticke stranky je verzia `1.0.0`
2. v `tekton/03-pipelinerun.yaml` nastavim `version` na `1.0.1` a spustim pipeline
3. po dobehnuti obnovim stranku, v paticke je `web 1.0.1` a `api 1.0.1`

To iste z prikazoveho riadku:

```bash
kubectl -n tasklist get deployments -o wide
```

## 4. Cloud

Zakladna cesta: jedna EC2 instancia s minikube. Terraform v adresari `terraform` vytvori:

- VPC `10.0.0.0/16` s jednym verejnym subnetom a Internet Gateway (modul `terraform-aws-modules/vpc/aws`)
- Security Group, ktora povoluje iba SSH (22) a port aplikacie (30080), oboje iba z mojej verejnej IP adresy
- SSH kluc, sukromna cast sa ulozi do `terraform/tasklist.pem` (nie je v gite)
- EC2 instanciu `c7i-flex.large` (2 vCPU, 4 GB RAM) s Ubuntu 24.04

Moju verejnu IP si Terraform zisti sam z `https://checkip.amazonaws.com`.

Vsetko ostatne robi `user_data.sh` pri prvom starte instancie: nainstaluje Docker, minikube, kubectl a Helm, spusti minikube, naklonuje tento repozitar a nasadi vsetky tri charty. Heslo do databazy sa vygeneruje priamo na instancii, takze nie je v Terraforme ani v gite.

Frontend je vystaveny cez NodePort 30080. Minikube sa spusta s `--ports=30080:30080`, aby bol port dostupny aj na vonkajsom rozhrani instancie.

### Pouzitie

```bash
aws sts get-caller-identity

cd terraform
terraform init
terraform plan
terraform apply
```

Po `apply` Terraform vypise adresu aplikacie a prikaz na SSH. Instalacia na instancii trva este par minut. Priebeh sa da pozriet cez SSH:

```bash
tail -f /var/log/cloud-init-output.log
```

### Zrusenie

```bash
terraform destroy
```

### Premenne

| Premenna | Default | Popis |
|---|---|---|
| `region` | `eu-north-1` | AWS region |
| `name` | `tasklist` | nazov projektu v nazvoch zdrojov |
| `vpc_cidr` | `10.0.0.0/16` | rozsah VPC |
| `public_subnet_cidr` | `10.0.1.0/24` | rozsah verejneho subnetu |
| `instance_type` | `c7i-flex.large` | typ instancie |
| `app_port` | `30080` | NodePort frontendu |
| `repo_url` | tento repozitar | odkial sa beru Helm charty |
| `app_version` | `1.0.0` | tag image a `APP_VERSION` |

## Bezpecnost

- hesla ani tokeny nie su v gite, v image ani vo `values.yaml`
- `MONGO_URL` a heslo do databazy su iba v Kubernetes Secrete
- token do Docker Hubu je v Secrete pripojenom na ServiceAccount pipeline
- pristup na EC2 je obmedzeny na moju IP adresu
- `*.tfstate`, `*.tfvars` a `*.pem` su v `.gitignore`

## Vysoka dostupnost

Frontend aj backend bezia v dvoch replikach a maju readiness probe, takze pri rolling update alebo pade jedneho podu aplikacia odpoveda dalej. MongoDB bezi v jednej replike s `emptyDir`, tak ako to urcuje zadanie.

## Poznamky

- Zadanie spomina endpoint `/readyz`, ale backend ma iba `/healthz`. Readiness aj liveness probe preto pouzivaju `/healthz`.
- Zdrojaky kopirujem do image po jednom (`server.js`, `public`), takze `.dockerignore` nemeni velkost image, iba zmensuje build context.
- Zadanie urcuje region `eu-central-1`. Moj AWS ucet na Free plane ma ako domovsky region prideleny `eu-north-1` (Stockholm) a zdroje v inych regionoch nepovoluje, preto je infrastruktura tam. Region je premenna `region`, na inom ucte staci `terraform apply -var region=eu-central-1`.
- Free plan nepovoluje `t3.medium`, pouzil som `c7i-flex.large`, ktory ma rovnake 2 vCPU a 4 GB RAM.
