# Chart `frontend`

Webové rozhranie aplikácie TaskList (Node.js, port 3000), jediný komponent dostupný zvonku.

## Čo vytvorí

- **Deployment** s nastaviteľným počtom inštancií
- **Service** s nastaviteľným typom
- **PodDisruptionBudget**, pri údržbe je vypnutá najviac jedna inštancia

## Inštalácia

```bash
helm upgrade --install tasklist-frontend ./charts/frontend -n tasklist --wait
```

## Hodnoty

| Hodnota | Predvolené | Význam |
|---|---|---|
| `replicaCount` | `2` | Počet inštancií |
| `image.repository` | `mokosova1/tasklist-frontend` | Docker image |
| `image.tag` | `"1.0.0"` | Konkrétna verzia, `latest` schéma odmietne |
| `image.pullPolicy` | `IfNotPresent` | Kedy sa image sťahuje |
| `config.backendUrl` | `http://tasklist-backend:8080` | `BACKEND_URL`, meno Service backendu |
| `config.appVersion` | `""` | `APP_VERSION` v pätičke, prázdne = `image.tag` |
| `service.type` | `NodePort` | `NodePort`, `LoadBalancer` alebo `ClusterIP` |
| `service.port` | `80` | Port Service |
| `service.nodePort` | `30080` | Port na uzle, iba pri `NodePort` |
| `service.annotations` | `{}` | Anotácie, napr. pre AWS load balancer |
| `resources` | pozri `values.yaml` | Minimum (`requests`) a maximum (`limits`) procesora a pamäte |
| `fullnameOverride` | `""` | Iné meno objektov, prázdne = meno releasu |

Hodnoty kontroluje `values.schema.json`, preklep alebo neplatná hodnota zastaví inštaláciu.

## Typ Service podľa prostredia

| Prostredie | Nastavenie |
|---|---|
| minikube lokálne a EC2 | `--set service.type=NodePort` (predvolené) |
| Amazon EKS | `--set service.type=LoadBalancer` |
| iba vnútri klastra | `--set service.type=ClusterIP` |

## Kontroly stavu

Liveness aj readiness volajú `/healthz`. Readiness zámerne nezávisí od backendu, stránka sa má zobraziť aj pri jeho výpadku.
