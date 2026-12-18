# CI/CD v Tektone

Pipeline stiahne kód z GitHubu, určí verziu, postaví oba images, nahrá ich na Docker Hub, nasadí charty a overí, že v klastri naozaj beží nová verzia.

```
prepare ──> build-frontend ──┐
        └─> build-backend  ──┴──> deploy ──> verify
        (CI)                      (CD)
```

| Súbor | Obsah |
|---|---|
| `00-namespaces.yaml` | namespace `cicd` (pipeline) a `tasklist` (aplikácia) |
| `01-rbac.yaml` | dva ServiceAccounty a ich práva |
| `10-task-prepare.yaml` | stiahnutie kódu a určenie verzie |
| `11-task-build-image.yaml` | build a push cez Kaniko |
| `12-task-deploy.yaml` | `helm upgrade --install` pre všetky tri charty |
| `13-task-verify.yaml` | kontrola verzie v bežiacej aplikácii |
| `20-pipeline.yaml` | poradie úloh |
| `run/pipelinerun.yaml` | jedno spustenie pipeline |

## Inštalácia

```bash
kubectl apply -f https://infra.tekton.dev/tekton-releases/pipeline/previous/v1.17.1/release.yaml
kubectl -n tekton-pipelines wait --for=condition=ready pod --all --timeout=300s
kubectl apply -f tekton/
```

Prihlásenie do Docker Hub, token (Read & Write) sa zadáva iba do príkazu a nikdy sa neukladá do gitu:

```bash
kubectl -n cicd create secret docker-registry docker-hub \
  --docker-server=https://index.docker.io/v1/ \
  --docker-username=mokosova1 --docker-password=TOKEN
```

## Spustenie

```bash
git tag v1.1.0 && git push origin main v1.1.0
kubectl create -f tekton/run/pipelinerun.yaml
tkn pipelinerun logs --last -f -n cicd
```

`PipelineRun` používa `generateName`, preto `kubectl create` a nie `apply`.

## Verzia

Verziu určuje Git, do pipeline sa nepíše ručne:

| Stav | Verzia |
|---|---|
| commit má tag `v1.1.0` | `1.1.0` |
| 2 commity po tagu `v1.1.0` | `1.1.1-dev.2.gabc1234` |
| parameter `version` je vyplnený | hodnota parametra |

Rovnaká hodnota sa použije ako tag image aj ako `APP_VERSION`. Tag `latest` sa nepoužíva, pretože Kubernetes by pri ňom nemal dôvod stiahnuť nový image.

## Rozhodnutia

- **Kaniko** stavia image bez Docker daemonu a bez privilegovaného kontajnera. Pôvodný projekt Googlu bol v júni 2025 archivovaný, preto sa používa udržiavaný nástupca `osscontainertools/kaniko`.
- **Oddelené práva.** Token do Docker Hub dostanú iba buildy. Meniť namespace `tasklist` smie iba nasadenie. Používa sa Role, nie ClusterRole, takže pipeline nemá prístup k zvyšku klastra.
- **Heslo do databázy** cez pipeline vôbec neprechádza. Vytvára a uchováva ho chart `mongodb`.
- **Krok `verify`** porovná verziu z `/version` a `/api/info` s tou, ktorú pipeline postavila. Ak v klastri ostane stará verzia, pipeline skončí chybou.
