output "app_url" {
  description = "Adresa aplikacie (funguje asi 5 az 10 minut po apply)"
  value       = module.minikube_host.app_url
}

output "ssh_command" {
  description = "Prihlasenie na server"
  value       = "ssh -i ~/.ssh/onpk ec2-user@${module.minikube_host.public_ip}"
}

output "allowed_from" {
  description = "Jedina adresa, ktora ma pristup"
  value       = local.admin_cidr
}
