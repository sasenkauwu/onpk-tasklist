variable "name" {
  description = "Meno VPC a jej casti"
  type        = string
}

variable "vpc_cidr" {
  description = "Rozsah IP adries celej siete"
  type        = string
}

variable "public_subnet_cidr" {
  description = "Rozsah IP adries verejneho subnetu"
  type        = string
}

variable "availability_zone" {
  description = "Zona, v ktorej subnet vznikne"
  type        = string
}
