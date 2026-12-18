output "vpc_id" {
  description = "ID siete"
  value       = module.vpc.vpc_id
}

output "public_subnet_id" {
  description = "ID verejneho subnetu"
  value       = module.vpc.public_subnets[0]
}
