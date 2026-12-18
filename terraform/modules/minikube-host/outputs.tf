output "public_ip" {
  description = "Verejna IP adresa servera"
  value       = aws_instance.this.public_ip
}

output "app_url" {
  description = "Adresa aplikacie"
  value       = "http://${aws_instance.this.public_ip}:${var.app_port}"
}
