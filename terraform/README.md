# Infraštruktúra v AWS (Terraform)

Terraform vytvorí sieť a jeden server EC2 (Elastic Compute Cloud). Server si pri prvom štarte sám nainštaluje Docker, minikube, kubectl a Helm a nasadí aplikáciu rovnakými Helm chartmi ako lokálne.

```
tvoj počítač ──(SSH 22, aplikácia 30080, iba z tvojej IP)──┐
                                                           v
VPC ── verejný subnet ── Internet Gateway ── EC2 ── Docker ── minikube ── TaskList
```

| Priečinok | Obsah |
|---|---|
| `modules/network` | VPC, verejný subnet a Internet Gateway cez oficiálny modul |
| `modules/minikube-host` | Security Group, SSH kľúč, server a inštalačný skript |
| `environments/dev`, `environments/prod` | samostatné prostredia, každé má vlastnú sieť aj vlastný state |

## Príprava (raz)

Vyžaduje Terraform 1.10+ a AWS CLI 2.32+.

```powershell
# 1. Prihlásenie cez prehliadač, na disku nie sú žiadne trvalé kľúče
aws login --profile signin --region eu-north-1
aws configure set region eu-north-1 --profile onpk
aws configure set credential_process "aws configure export-credentials --profile signin --format process" --profile onpk
$env:AWS_PROFILE = "onpk"

# 2. Bucket na state, vzniká mimo tohto projektu
$bucket = "onpk-tfstate-" + (aws sts get-caller-identity --query Account --output text)
aws s3api create-bucket --bucket $bucket --create-bucket-configuration LocationConstraint=eu-north-1
aws s3api put-bucket-versioning --bucket $bucket --versioning-configuration Status=Enabled

# 3. SSH kľúč
ssh-keygen -t ed25519 -f $HOME\.ssh\onpk
```

## Vytvorenie

```powershell
cd terraform/environments/dev
terraform init "-backend-config=bucket=$bucket"
terraform plan
terraform apply
```

Adresu aplikácie vypíše `terraform output app_url`. Server sa po `apply` ešte niekoľko minút inštaluje, priebeh ukáže:

```bash
sudo tail -f /var/log/cloud-init-output.log   # inštalácia nástrojov
journalctl -u tasklist -f                     # minikube a Helm
```

## Zrušenie

```powershell
terraform destroy
```

Potom v konzole skontrolujte, že neostala bežiaca inštancia ani Elastic IP. Bucket so state ostáva zámerne.

## Rozhodnutia

- **Región Štokholm (`eu-north-1`) namiesto Frankfurtu.** Zjednodušená registrácia AWS pridelí účtom z Európy Štokholm a región sa nedá zmeniť. Frankfurt by vyžadoval prechod na platený plán a nezvratnú aktiváciu rozšírených funkcií. Región je premenná `region`, po zmene stačí upraviť ju a blok `backend`.
- **Bez IAM používateľa.** Tento typ účtu nemá root používateľa. `aws login` použije prihlásenie vlastníka projektu a dáva iba dočasné údaje.
- **Typ servera `m7i-flex.large`** (2 vCPU, 8 GB). Odporúčaný `t3.medium` nie je medzi typmi oprávnenými pre Free Tier pri nových účtoch, tento áno.
- **Prístup iba z jednej adresy.** Terraform si zistí verejnú IP počítača, z ktorého beží. Validácia odmietne `0.0.0.0/0`. Po zmene IP stačí znova `terraform apply`.
- **State v S3** so zámkom `use_lockfile`, šifrovaný a s históriou verzií. DynamoDB netreba.
- **Bez hesiel v kóde.** Heslo do databázy vygeneruje Helm chart priamo v klastri, Terraform ho nepozná, takže nie je ani v state.
- **NodePort 30080.** Port musí sedieť na troch miestach: Service, Security Group a `minikube start --ports`. Všetky tri riadi jedna premenná `app_port`.
- **Reštart servera.** Aplikáciu spúšťa systemd služba `tasklist`, takže nabehne aj po reštarte. Verejná IP sa po vypnutí a zapnutí zmení.
- **Dostupnosť.** Jeden server je jediný bod zlyhania, vyplýva to zo základnej cesty zadania. Výpadok podu aplikácia prežije, výpadok servera nie. To rieši až Amazon EKS s uzlami vo viacerých zónach.
