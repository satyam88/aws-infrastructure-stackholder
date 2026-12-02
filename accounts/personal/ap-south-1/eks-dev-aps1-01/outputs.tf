# ---- hand-off to GitOps (scripts/new-cluster.sh --from-terraform reads these) ----
output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "region" {
  value = data.aws_region.current.region
}

output "cluster_name" {
  value = module.eks_cluster.cluster_name
}

output "profile" {
  value = local.profile
}

output "azs" {
  value = var.azs
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "efs_id" {
  value = module.efs.efs_id
}

output "target_group_arn" {
  value = module.api_edge.target_group_arn
}

output "domain" {
  value = var.zone_name
}

# ---- informational ----
output "api_url" {
  value = module.api_edge.api_url
}

output "cluster_endpoint" {
  value = module.eks_cluster.cluster_endpoint
}

output "karpenter_node_role_name" {
  value = module.karpenter.node_role_name
}

output "karpenter_queue_name" {
  value = module.karpenter.queue_name
}

output "irsa_role_names" {
  value = module.irsa_roles.role_names
}

output "update_kubeconfig" {
  value = "aws eks update-kubeconfig --region ${data.aws_region.current.region} --name ${module.eks_cluster.cluster_name} --alias ${module.eks_cluster.cluster_name}"
}
