# Chart `mongodb`

MongoDB databáza pre aplikáciu TaskList, oficiálny image `mongo:7`.

## Čo vytvorí

- **Secret** s menom, heslom a hotovým connection stringom (`MONGO_URL`)
- **Deployment** s jednou inštanciou a úložiskom `emptyDir`
- **Service** typu ClusterIP na porte 27017

## Inštalácia

```bash
helm upgrade --install tasklist-mongodb ./charts/mongodb -n tasklist --create-namespace --wait
```

## Hodnoty

| Hodnota | Predvolené | Význam |
|---|---|---|
| `auth.username` | `""` | Meno, prázdne = vygeneruje sa |
| `auth.password` | `""` | Heslo, prázdne = vygeneruje sa |
| `image.repository` | `mongo` | Docker image |
| `image.tag` | `"7"` | Konkrétna verzia, `latest` schéma odmietne |
| `image.pullPolicy` | `IfNotPresent` | Kedy sa image sťahuje |
| `service.port` | `27017` | Port v klastri |
| `resources` | pozri `values.yaml` | Minimum (`requests`) a maximum (`limits`) procesora a pamäte |
| `fullnameOverride` | `""` | Iné meno objektov, prázdne = meno releasu |

Hodnoty kontroluje `values.schema.json`, preklep alebo neplatná hodnota zastaví inštaláciu.

## Prihlasovacie údaje

Meno ani heslo nie sú v gite. Pri prvej inštalácii ich chart vygeneruje, pri každom ďalšom `helm upgrade` načíta existujúci Secret cez funkciu `lookup`. Heslo sa preto upgradom nikdy nezmení a backend neprestane fungovať. Existujúci Secret má prednosť aj pred hodnotou zadanou cez `--set auth.password`.

Po `helm uninstall` vznikne pri novej inštalácii nové heslo. Backend treba potom reštartovať: `kubectl -n tasklist rollout restart deployment/tasklist-backend`.

## Obmedzenia

Úložisko je `emptyDir`, pri zániku podu sa dáta stratia.
