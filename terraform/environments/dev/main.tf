locals {
  name       = "tasklist-${var.environment}"
  admin_cidr = coalesce(var.admin_cidr, "${chomp(data.http.my_ip.response_body)}/32")
  zone       = sort(data.aws_ec2_instance_type_offerings.this.locations)[0]
}

# Verejna IP pocitaca, z ktoreho sa terraform spusta
data "http" "my_ip" {
  url = "https://checkip.amazonaws.com"
}

# Zona, v ktorej je dana velkost servera dostupna
data "aws_ec2_instance_type_offerings" "this" {
  location_type = "availability-zone"

  filter {
    name   = "instance-type"
    values = [var.instance_type]
  }
}

module "network" {
  source = "../../modules/network"

  name               = local.name
  vpc_cidr           = var.vpc_cidr
  public_subnet_cidr = cidrsubnet(var.vpc_cidr, 8, 1)
  availability_zone  = local.zone
}

module "minikube_host" {
  source = "../../modules/minikube-host"

  name          = local.name
  vpc_id        = module.network.vpc_id
  subnet_id     = module.network.public_subnet_id
  instance_type = var.instance_type
  admin_cidr    = local.admin_cidr
  public_key    = trimspace(file(pathexpand(var.public_key_path)))
  repo_url      = var.repo_url
  app_version   = var.app_version
}
