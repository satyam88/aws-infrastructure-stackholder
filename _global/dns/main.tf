variable "zone_name" {
  type = string
}

module "zone" {
  source = "git::https://github.com/satyam88/terraform-aws-modules.git//modules/route53-zone?ref=v0.1.0"

  zone_name = var.zone_name
}

output "zone_id" {
  value = module.zone.zone_id
}

output "zone_name" {
  value = module.zone.zone_name
}

output "name_servers" {
  description = "Add these as NS record 'aws' in the parent zone cloudcortex.in."
  value       = module.zone.name_servers
}
