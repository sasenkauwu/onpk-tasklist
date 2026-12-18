variable "name" {
  description = "Meno servera a suvisiacich objektov"
  type        = string
}

variable "vpc_id" {
  description = "ID siete"
  type        = string
}

variable "subnet_id" {
  description = "ID verejneho subnetu"
  type        = string
}

variable "instance_type" {
  description = "Velkost servera, minimalne 2 vCPU a 4 GB RAM"
  type        = string
}

variable "admin_cidr" {
  description = "Jedina adresa, z ktorej je dostupne SSH a aplikacia"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && !endswith(var.admin_cidr, "/0")
    error_message = "Zadajte IPv4 rozsah, napr. 203.0.113.10/32. Pristup pre cely internet nie je povoleny."
  }
}

variable "public_key" {
  description = "Verejny SSH kluc"
  type        = string
}

variable "app_port" {
  description = "NodePort, na ktorom je aplikacia"
  type        = number
  default     = 30080

  validation {
    condition     = var.app_port >= 30000 && var.app_port <= 32767
    error_message = "NodePort musi byt v rozsahu 30000 az 32767."
  }
}

variable "repo_url" {
  description = "Git repozitar s Helm chartmi"
  type        = string
}

variable "app_version" {
  description = "Verzia aplikacie. Git tag je v<verzia>, tag images je <verzia>."
  type        = string
}
