# Oficialny modul vytvori VPC, verejny subnet, Internet Gateway a smerovaciu tabulku.
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.9"

  name = var.name
  cidr = var.vpc_cidr

  azs                     = [var.availability_zone]
  public_subnets          = [var.public_subnet_cidr]
  map_public_ip_on_launch = true

  # NAT Gateway je platena a jeden verejny server ju nepotrebuje.
  enable_nat_gateway = false
}
