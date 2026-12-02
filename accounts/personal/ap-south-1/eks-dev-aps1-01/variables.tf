variable "cluster_name" {
  description = "eks-<profile>-<regioncode>-<NN>"
  type        = string

  validation {
    condition     = can(regex("^eks-(dev|qa|perf|prod)-[a-z0-9]+-[0-9]{2}$", var.cluster_name))
    error_message = "cluster_name must look like eks-<dev|qa|perf|prod>-<regioncode>-<NN>."
  }
}

variable "kubernetes_version" {
  type = string
}

variable "azs" {
  type = list(string)
}

variable "vpc_cidr" {
  type = string
}

variable "private_subnets" {
  type = list(string)
}

variable "public_subnets" {
  type = list(string)
}

variable "zone_name" {
  description = "Delegated zone created by _global/dns."
  type        = string
}

variable "endpoint_public_access_cidrs" {
  description = "Set via TF_VAR_endpoint_public_access_cidrs (scripts/tf.sh detects your IP) or the CI variable EKS_PUBLIC_ACCESS_CIDRS."
  type        = list(string)
}

variable "cluster_admin_arns" {
  description = "Set via TF_VAR_cluster_admin_arns / CI variable CLUSTER_ADMIN_ARNS. Never committed."
  type        = list(string)
  default     = []
}

variable "include_ci_apply_role" {
  description = "Also grant cluster admin to github-actions-terraform-apply (apply _global/github-oidc first)."
  type        = bool
  default     = true
}

variable "tenant_throttling" {
  description = "Per-tenant API Gateway throttling."
  type = map(object({
    rate_limit  = number
    burst_limit = number
  }))
  default = {}
}

variable "jwt_authorizer" {
  type = object({
    issuer   = string
    audience = list(string)
  })
  default = null
}
