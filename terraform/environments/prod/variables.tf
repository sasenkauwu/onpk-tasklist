variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "environment" {
  description = "Meno prostredia"
  type        = string
}

variable "vpc_cidr" {
  description = "Rozsah IP adries siete"
  type        = string
}

variable "instance_type" {
  description = "Velkost servera, minimalne 2 vCPU a 4 GB RAM"
  type        = string
}

variable "app_version" {
  description = "Nasadena verzia aplikacie (git tag bez v)"
  type        = string
}

variable "repo_url" {
  description = "Git repozitar s Helm chartmi"
  type        = string
  default     = "https://github.com/sasenkauwu/onpk-tasklist.git"
}

variable "public_key_path" {
  description = "Cesta k verejnemu SSH klucu"
  type        = string
  default     = "~/.ssh/onpk.pub"
}

variable "admin_cidr" {
  description = "Adresa s pristupom k serveru. Prazdne = zisti sa aktualna verejna IP."
  type        = string
  default     = null
}
