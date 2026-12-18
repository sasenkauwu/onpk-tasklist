# Chart `backend`

REST API aplikácie TaskList (Node.js, port 8080).

## Čo vytvorí

- **Deployment** s nastaviteľným počtom inštancií
- **Service** typu ClusterIP, zvonku klastra nie je dostupný
- **PodDisruptionBudget**, pri údržbe je vypnutá najviac jedna inštancia

## Inštalácia

```bash
helm upgrade --install tasklist-backend ./charts/backend -n tasklist --wait
```

## Hodnoty

| Hodnota | Predvolené | Význam |
|---|---|---|
| `replicaCount` | `2` | Počet inštancií |
| `image.repository` | `mokosova1/tasklist-backend` | Docker image |
| `image.tag` | `"1.0.0"` | Konkrétna verzia, `latest` schéma odmietne |
| `image.pullPolicy` | `IfNotPresent` | Kedy sa image sťahuje |
| `config.appVersion` | `""` | `APP_VERSION` v pätičke, prázdne = `image.tag` |
| `config.mongoDatabase` | `todos` | Meno databázy (`MONGO_DB`) |
| `mongodb.existingSecret` | `tasklist-mongodb` | Secret, z ktorého sa číta `MONGO_URL` |
| `mongodb.urlKey` | `MONGO_URL` | Kľúč v Secrete |
| `service.port` | `8080` | Port v klastri |
| `resources` | pozri `values.yaml` | Minimum (`requests`) a maximum (`limits`) procesora a pamäte |
| `fullnameOverride` | `""` | Iné meno objektov, prázdne = meno releasu |

Hodnoty kontroluje `values.schema.json`, preklep alebo neplatná hodnota zastaví inštaláciu.

## Kontroly stavu

- **liveness** volá `/healthz`. Ak proces neodpovedá, kontajner sa reštartuje.
- **readiness** číta `databaseConnected` z `/api/info`. Pod dostane požiadavky až po pripojení k databáze.

Zadanie spomína endpoint `/readyz`, dodaný zdrojový kód ho však neobsahuje. Kód sa meniť nemal, preto sa tá istá informácia číta z `/api/info`.

Chart `mongodb` treba nainštalovať ako prvý, inak pody čakajú na chýbajúci Secret.
