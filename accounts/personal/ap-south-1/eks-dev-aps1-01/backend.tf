# Bucket is account-specific and passed at init time (scripts/tf.sh):
#   terraform init -backend-config="bucket=tfstate-<account_id>-ap-south-1"
terraform {
  backend "s3" {
    key          = "accounts/personal/ap-south-1/eks-dev-aps1-01/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
