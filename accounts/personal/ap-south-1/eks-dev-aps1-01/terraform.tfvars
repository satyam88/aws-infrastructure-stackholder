cluster_name       = "eks-dev-aps1-01"
kubernetes_version = "1.36"

azs             = ["ap-south-1a", "ap-south-1b"]
vpc_cidr        = "10.20.0.0/16"
private_subnets = ["10.20.0.0/19", "10.20.32.0/19"]
public_subnets  = ["10.20.200.0/24", "10.20.201.0/24"]

zone_name = "aws.cloudcortex.in"

tenant_throttling = {
  team-a = { rate_limit = 50, burst_limit = 100 }
  team-b = { rate_limit = 50, burst_limit = 100 }
  team-c = { rate_limit = 50, burst_limit = 100 }
}

# jwt_authorizer = {
#   issuer   = "https://cognito-idp.ap-south-1.amazonaws.com/<pool-id>"
#   audience = ["<app-client-id>"]
# }
