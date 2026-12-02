data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_partition" "current" {}

data "aws_route53_zone" "this" {
  name         = var.zone_name
  private_zone = false
}

locals {
  # eks-<profile>-<regioncode>-<NN>
  profile = split("-", var.cluster_name)[1]
  is_prod = local.profile == "prod"

  ci_apply_role = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/github-actions-terraform-apply"
  admin_arns    = distinct(concat(var.cluster_admin_arns, var.include_ci_apply_role ? [local.ci_apply_role] : []))

  tags = {
    cluster = var.cluster_name
    profile = local.profile
  }
}

# 1. network ------------------------------------------------------------------
module "vpc" {
  source = "git::https://github.com/satyam88/terraform-aws-modules.git//modules/vpc?ref=v0.1.0"

  name               = var.cluster_name
  cluster_name       = var.cluster_name
  cidr               = var.vpc_cidr
  azs                = var.azs
  private_subnets    = var.private_subnets
  public_subnets     = var.public_subnets
  single_nat_gateway = !local.is_prod
  tags               = local.tags
}

# 2. cluster ------------------------------------------------------------------
module "eks_cluster" {
  source = "git::https://github.com/satyam88/terraform-aws-modules.git//modules/eks-cluster?ref=v0.1.0"

  cluster_name                 = var.cluster_name
  kubernetes_version           = var.kubernetes_version
  vpc_id                       = module.vpc.vpc_id
  subnet_ids                   = module.vpc.private_subnet_ids
  endpoint_public_access_cidrs = var.endpoint_public_access_cidrs
  cluster_admin_arns           = local.admin_arns
  tags                         = local.tags
}

# 3. karpenter ----------------------------------------------------------------
module "karpenter" {
  source = "git::https://github.com/satyam88/terraform-aws-modules.git//modules/karpenter?ref=v0.1.0"

  cluster_name = module.eks_cluster.cluster_name
  tags         = local.tags
}

# 4. IRSA roles for platform controllers --------------------------------------
module "irsa_roles" {
  source = "git::https://github.com/satyam88/terraform-aws-modules.git//modules/irsa-roles?ref=v0.1.0"

  cluster_name      = module.eks_cluster.cluster_name
  profile           = local.profile
  oidc_provider_arn = module.eks_cluster.oidc_provider_arn
  route53_zone_arns = [data.aws_route53_zone.this.arn]
  tags              = local.tags
}

# 5. shared storage -----------------------------------------------------------
module "efs" {
  source = "git::https://github.com/satyam88/terraform-aws-modules.git//modules/efs?ref=v0.1.0"

  name           = var.cluster_name
  vpc_id         = module.vpc.vpc_id
  vpc_cidr_block = module.vpc.vpc_cidr_block
  subnet_ids     = module.vpc.private_subnet_ids
  tags           = local.tags
}

# 6. public edge: API Gateway -> VPC link -> internal NLB -> Envoy ------------
module "api_edge" {
  source = "git::https://github.com/satyam88/terraform-aws-modules.git//modules/api-edge?ref=v0.1.0"

  name                   = var.cluster_name
  zone_id                = data.aws_route53_zone.this.zone_id
  zone_name              = var.zone_name
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids     = module.vpc.private_subnet_ids
  node_security_group_id = module.eks_cluster.node_security_group_id
  tenants                = var.tenant_throttling
  jwt_authorizer         = var.jwt_authorizer
  tags                   = local.tags
}
