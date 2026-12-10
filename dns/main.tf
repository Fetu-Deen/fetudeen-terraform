resource "aws_route53_zone" "main" {
  name = "fetudeen.com"
}

output "name_servers" {
  description = "Name servers assigned by Route 53 - paste these into Porkbun"
  value       = aws_route53_zone.main.name_servers
}