# TaskList - semestrálka ONPK

Alexandra Mokošová, 2026/27

Runbook, ako som appku zabalila, nasadila lokálne a potom v AWS.

Všetko som púšťala na Windowse v PowerShelli. Treba docker, minikube, kubectl, helm, tkn, terraform (aspoň 1.10) a aws cli (aspoň 2.32).

## 1. Kontajnery

```powershell
cd $HOME\onpk-tasklist
docker build -t mokosova1/tasklist-backend:1.0.0 ./backend
docker build -t mokosova1/tasklist-frontend:1.0.0 ./frontend
```

Vyskúšanie:

```powershell
docker run -d --name backend -p 8080:8080 -e APP_VERSION=1.0.0 mokosova1/tasklist-backend:1.0.0
docker run -d --name frontend -p 3000:3000 -e APP_VERSION=1.0.0 mokosova1/tasklist-frontend:1.0.0
curl.exe http://localhost:8080/api/info
docker exec backend whoami
docker images "mokosova1/*"
```

`whoami` má vypísať `node`, teda nie root. Na http://localhost:3000 je "backend unreachable", to je v poriadku, kontajnery sa takto nevidia.

<img src="docs/01-docker-frontend.png" alt="frontend bez backendu" width="650">

Upratanie a push na Docker Hub:

```powershell
docker rm -f frontend backend
docker login
docker push mokosova1/tasklist-backend:1.0.0
docker push mokosova1/tasklist-frontend:1.0.0
```

## 2. Helm v minikube

```powershell
minikube start -p onpk --driver=docker --cpus=4 --memory=6g --ports=127.0.0.1:30080:30080
minikube profile onpk
kubectl get nodes

foreach ($c in 'mongodb','backend','frontend') { helm lint ./charts/$c }

helm upgrade --install tasklist-mongodb ./charts/mongodb -n tasklist --create-namespace --wait
helm upgrade --install tasklist-backend ./charts/backend -n tasklist --wait
helm upgrade --install tasklist-frontend ./charts/frontend -n tasklist --wait
kubectl -n tasklist get pods,svc
```

Databáza musí ísť prvá, backend si z nej berie Secret. Heslo sa nikde nezadáva, chart si ho vygeneruje.

Má bežať 5 podov. Appka je na http://localhost:30080 a v pätičke má svietiť "connected".

Viac podov backendu:

```powershell
helm upgrade --install tasklist-backend ./charts/backend -n tasklist --set replicaCount=3 --wait
kubectl -n tasklist get pods,svc
```

Po obnovení stránky sa v pätičke mení meno podu:

<img src="docs/02-helm-aplikacia.png" alt="prvý pod" width="650">

<img src="docs/03-helm-iny-pod.png" alt="iný pod" width="650">

Čo sa dá nastaviť, je popísané pri chartoch: [mongodb](charts/mongodb), [backend](charts/backend), [frontend](charts/frontend).

## 3. Pipeline v Tektone

```powershell
kubectl apply -f https://infra.tekton.dev/tekton-releases/pipeline/previous/v1.17.1/release.yaml
kubectl -n tekton-pipelines wait --for=condition=ready pod --all --timeout=300s
kubectl apply -f tekton/
```

Token z Docker Hubu (Read & Write), prvý riadok si ho vypýta:

```powershell
$t = (New-Object System.Net.NetworkCredential('', (Read-Host 'Docker Hub token' -AsSecureString))).Password
kubectl -n cicd create secret docker-registry docker-hub --docker-server=https://index.docker.io/v1/ --docker-username=mokosova1 --docker-password=$t
Remove-Variable t
```

Spustenie, verzia sa berie z git tagu:

```powershell
git tag v1.1.0
git push origin main v1.1.0
kubectl create -f tekton/run/pipelinerun.yaml
tkn pipelinerun logs --last -f -n cicd
```

Tag v1.1.0 už v repozitári je, pri ďalšej verzii treba dať nové číslo.

Kontrola:

```powershell
tkn pipelinerun list -n cicd
tkn taskrun list -n cicd
kubectl -n tasklist get pods
```

Na konci logu má byť `OK: v klastri bezi verzia 1.1.0` a to isté číslo v pätičke pri web aj api.

<img src="docs/06-pipeline.png" alt="úlohy pipeline" width="650">

Pred spustením pipeline:

<img src="docs/04-verzia-pred.png" alt="verzia 1.0.0" width="650">

Po nej:

<img src="docs/05-verzia-po.png" alt="verzia 1.1.0" width="650">

## 4. AWS cez Terraform

Prihlásenie:

```powershell
cd $HOME\onpk-tasklist\terraform\environments\dev
aws login --profile signin --region eu-north-1
aws configure set region eu-north-1 --profile onpk
aws configure set credential_process "aws configure export-credentials --profile signin --format process" --profile onpk
$env:AWS_PROFILE = "onpk"
aws sts get-caller-identity
```

Bucket na state a ssh kľúč, stačí raz:

```powershell
$bucket = "onpk-tfstate-" + (aws sts get-caller-identity --query Account --output text)
aws s3api create-bucket --bucket $bucket --create-bucket-configuration LocationConstraint=eu-north-1
aws s3api put-bucket-versioning --bucket $bucket --versioning-configuration Status=Enabled

mkdir $HOME\.ssh -Force
ssh-keygen -t ed25519 -f $HOME\.ssh\onpk
```

Nasadenie:

```powershell
terraform init "-backend-config=bucket=$bucket"
terraform validate
terraform plan
terraform apply
```

Plan má ukázať `15 to add`. Apply na konci vypíše `app_url`, server sa potom ešte pár minút inštaluje. Dostane sa naň iba IP, z ktorej bol pustený apply.

Ako je na tom inštalácia, vidno na serveri:

```powershell
ssh -i $HOME\.ssh\onpk ec2-user@VEREJNA_IP
sudo tail -n 40 /var/log/cloud-init-output.log
```

Appka na verejnej IP, server a security group:

<img src="docs/07-aws-aplikacia.png" alt="appka v AWS" width="650">

<img src="docs/08-aws-ec2.png" alt="EC2 server" width="650">

<img src="docs/09-aws-security-group.png" alt="security group" width="650">

Vypnutie:

```powershell
terraform destroy
```

## Čo je inak ako v zadaní

- `/readyz` v kóde backendu nie je, pripravenosť preto zisťujem z `/api/info`.
- Región je Štokholm a nie Frankfurt. AWS mi ho pridelilo pri registrácii a zmeniť sa dá len s plateným plánom.
- Namiesto `t3.medium` je `m7i-flex.large`, lebo t3.medium nie je vo Free Tier.

## Bonusy

- verzia images z git tagu, kontajnery nebežia pod rootom
- `.dockerignore`: backend má s ním aj bez neho 264 MB, lebo v Dockerfile kopírujem len konkrétne súbory
- `values.schema.json`, limity a health checky v chartoch
- state v S3 so zámkom, terraform moduly, dev a prod, inštalácia cez user_data
