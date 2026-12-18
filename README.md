# TaskList: od zdrojového kódu po AWS

Semestrálna práca z predmetu Orchestračné nástroje pre kontajnery (ONPK), 2026/2027.
Autorka: Alexandra Mokošová

Aplikácia TaskList zabalená do kontajnerov, nasadená Helm chartmi do Kubernetes, s automatickým buildom a nasadením v Tektone a s infraštruktúrou v AWS popísanou v Terraforme.

```mermaid
flowchart LR
  U[Prehliadač] -->|NodePort 30080| F[frontend<br/>2 pody]
  subgraph K[minikube, namespace tasklist]
    F -->|BACKEND_URL| B[backend<br/>2 pody]
    B -->|MONGO_URL zo Secretu| M[(mongodb<br/>1 pod)]
  end
```

Von z klastra je dostupný iba frontend. Backend aj databáza majú Service typu ClusterIP.

## Obsah repozitára

| Priečinok | Obsah |
|---|---|
| [`frontend/`](frontend), [`backend/`](backend) | zdrojový kód aplikácie (nezmenený), Dockerfile a `.dockerignore` |
| [`charts/`](charts) | Helm charty [`mongodb`](charts/mongodb), [`backend`](charts/backend), [`frontend`](charts/frontend) |
| [`tekton/`](tekton) | CI/CD pipeline |
| [`terraform/`](terraform) | infraštruktúra v AWS |
| [`docs/`](docs) | screenshoty a pôvodný popis aplikácie |

Images na Docker Hube: [tasklist-frontend](https://hub.docker.com/r/mokosova1/tasklist-frontend), [tasklist-backend](https://hub.docker.com/r/mokosova1/tasklist-backend)

## Rýchle spustenie

Lokálne, potrebný je Docker, minikube, kubectl a Helm:

```bash
minikube start --driver=docker --cpus=4 --memory=6g --ports=127.0.0.1:30080:30080

helm upgrade --install tasklist-mongodb  ./charts/mongodb  -n tasklist --create-namespace --wait
helm upgrade --install tasklist-backend  ./charts/backend  -n tasklist --wait
helm upgrade --install tasklist-frontend ./charts/frontend -n tasklist --wait
```

Aplikácia beží na http://localhost:30080. Postup pre CI/CD je v [`tekton/README.md`](tekton/README.md), pre AWS v [`terraform/README.md`](terraform/README.md).

## 1. Kontajnerizácia

- Základ je oficiálny `node:24-alpine`. Zadanie žiada Node.js 20 alebo novší, vetva 20 už nemá podporu.
- Najprv sa kopíruje zoznam balíčkov a až potom kód. Pri zmene kódu sa tak balíčky neinštalujú znova.
- `npm ci --omit=dev` nainštaluje iba produkčné balíčky, presne podľa `package-lock.json`.
- Kontajner beží pod používateľom 1000 (`node`), nie pod rootom.
- V image nie je žiadna konfigurácia ani heslo, všetko prichádza cez premenné prostredia.

Porovnanie veľkosti image backendu (`docker images`, čistý build s `--no-cache`):

| Build | Veľkosť na disku | Veľkosť obsahu |
|---|---|---|
| s `.dockerignore` | 264 MB | 65,7 MB |
| bez `.dockerignore` | 264 MB | 65,7 MB |

Veľkosť je rovnaká, pretože Dockerfile kopíruje iba vymenované súbory (`package.json`, `package-lock.json`, `server.js`) a nie celý priečinok cez `COPY . .`. Súbor `.dockerignore` tu slúži ako poistka: ak by sa tam `COPY . .` niekedy dostalo, do image sa nedostane lokálny `node_modules`, `.env` ani história gitu.

Frontend spustený samostatne. Hlásenie `backend unreachable` je tu správny výsledok:

![Frontend bez backendu](docs/01-docker-frontend.png)

## 2. Helm

- **Heslo do databázy** nie je v gite ani vo `values.yaml`. Chart `mongodb` ho vygeneruje pri prvej inštalácii a pri každom upgrade načíta existujúci Secret. Backend si celý `MONGO_URL` berie z tohto Secretu.
- **Typ Service** frontendu je hodnota `service.type`: `NodePort` pre minikube a EC2, `LoadBalancer` pre Amazon EKS. Šablóna sa nemení.
- **Dostupnosť:** frontend a backend majú po 2 inštancie, výmena prebieha bez výpadku (`maxUnavailable: 0`) a pri údržbe uzla môže byť vypnutá najviac jedna inštancia (PodDisruptionBudget).
- **Kontroly stavu:** liveness volá `/healthz`. Readiness backendu čaká na pripojenie k databáze.
- **Validácia:** `values.schema.json` odmietne preklep v názve hodnoty, neplatný typ Service aj tag `latest`.

| Aplikácia v klastri | Iná inštancia backendu v pätičke |
|---|---|
| ![Aplikácia](docs/02-helm-aplikacia.png) | ![Iný pod](docs/03-helm-iny-pod.png) |

## 3. CI/CD

```
prepare ──> build-frontend + build-backend ──> deploy ──> verify
```

- Verziu určuje Git tag: `v1.1.0` znamená verziu `1.1.0` pre oba images aj pre `APP_VERSION`.
- Images stavia Kaniko, bez Docker daemona a bez privilegovaného kontajnera.
- Token do Docker Hub je Kubernetes Secret pripojený k ServiceAccountu, ktorý používajú iba buildy.
- Nasadenie beží pod iným ServiceAccountom s právami iba v namespace `tasklist`.
- Krok `verify` sa opýta bežiacej aplikácie na verziu. Ak v klastri ostala stará, pipeline skončí chybou.

| Pred spustením pipeline (1.0.0) | Po dobehnutí (1.1.0) |
|---|---|
| ![Verzia 1.0.0](docs/04-verzia-pred.png) | ![Verzia 1.1.0](docs/05-verzia-po.png) |

![Priebeh pipeline](docs/06-pipeline.png)

## 4. Cloud

Základná cesta: jeden server EC2 s minikube. Terraform vytvorí sieť (VPC), verejný subnet s Internet Gateway, Security Group a server. Server si cez `user_data` sám nainštaluje nástroje a nasadí aplikáciu tými istými chartmi, bez ručného zásahu.

- SSH a port aplikácie sú otvorené iba pre jednu verejnú IP adresu. Rozsah `0.0.0.0/0` odmietne validácia.
- State je v S3 so zámkom (`use_lockfile`), šifrovaný a s históriou verzií.
- Kód je rozdelený do modulov a má samostatné prostredia `dev` a `prod`. Nasadené bolo `dev`.

![Aplikácia v AWS](docs/07-aws-aplikacia.png)

| Server | Security Group |
|---|---|
| ![EC2](docs/08-aws-ec2.png) | ![Security Group](docs/09-aws-security-group.png) |

## Kde sa riešenie líši od zadania a prečo

| Zadanie | Riešenie | Dôvod |
|---|---|---|
| Backend má endpoint `/readyz` | Readiness číta `databaseConnected` z `/api/info` | Dodaný kód `/readyz` neobsahuje a meniť sa nemal |
| Región Frankfurt | Štokholm (`eu-north-1`) | Nový typ AWS účtu ho pridelí pevne, Frankfurt vyžaduje platený plán a nezvratnú zmenu účtu |
| Napríklad `t3.medium` | `m7i-flex.large` (2 vCPU, 8 GB) | `t3.medium` nie je medzi typmi pre Free Tier pri nových účtoch |

## Splnené bonusy

- **Kontajnery:** sémantické verzie, beh bez roota, `.dockerignore` s porovnaním veľkosti
- **Helm:** validácia hodnôt, limity zdrojov, liveness a readiness
- **CI/CD:** sémantická verzia z Git tagu
- **Cloud:** state v S3 so zámkom, moduly a prostredia, inštalácia cez `user_data`

## Známe obmedzenia

- Databáza používa `emptyDir`, pri zániku podu sa dáta stratia. Zadanie to tak určuje. V produkcii by tu bol StatefulSet s perzistentným úložiskom alebo spravovaná databáza.
- Databáza a server v AWS sú po jednom, ich výpadok aplikáciu zastaví. Výpadok podu frontendu alebo backendu nie.
- `npm audit` hlási zraniteľnosť v balíčku `mongodb` 6.x. Týka sa pripojenia cez `mongodb+srv` a prihlásenia OIDC, aplikácia nepoužíva ani jedno. Oprava vyžaduje verziu 7, teda zásah do dodaného kódu.

## Zrušenie prostredia

```bash
cd terraform/environments/dev && terraform destroy
minikube delete
```
