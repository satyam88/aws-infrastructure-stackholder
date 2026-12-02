variable "github_owner" {
  type = string
}

variable "repositories" {
  type = list(string)
}

variable "state_bucket_name" {
  description = "Set by scripts/tf.sh (tfstate-<account_id>-ap-south-1)."
  type        = string
}

module "github_oidc" {
  source = "git::https://github.com/satyam88/terraform-aws-modules.git//modules/github-oidc?ref=v0.1.0"

  github_owner      = var.github_owner
  repositories      = var.repositories
  state_bucket_name = var.state_bucket_name
}

output "plan_role_arn" {
  value = module.github_oidc.plan_role_arn
}

output "apply_role_arn" {
  value = module.github_oidc.apply_role_arn
}
