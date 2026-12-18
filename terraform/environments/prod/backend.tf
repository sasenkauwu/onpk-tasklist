# State je v S3 so zamkom (use_lockfile), nie na disku.
# Meno bucketu sa zadava pri init: terraform init "-backend-config=bucket=MENO"
terraform {
  backend "s3" {
    key          = "onpk/prod/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}
