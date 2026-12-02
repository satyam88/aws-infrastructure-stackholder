# aws-infrastructure-stackholder

Terraform **live configuration** for the multi-tenant EKS platform (layer 01).
One directory = one stack = one Terraform state. All logic lives in versioned modules from
[`terraform-aws-modules`](https://github.com/satyam88/terraform-aws-modules) (`?ref=v0.1.0`).

```
_global/
  dns/              aws.cloudcortex.in hosted zone (+ name servers for NS delegation)
  github-oidc/      GitHub OIDC provider, terraform plan/apply roles
accounts/
  personal/
    ap-south-1/
      eks-dev-aps1-01/   vpc -> eks-cluster -> karpenter -> irsa-roles -> efs -> api-edge
scripts/
  bootstrap-state-bucket.sh   tfstate-<account_id>-ap-south-1 (versioned, encrypted)
  tf.sh                        terraform wrapper (backend bucket + env-only variables)
  delegate-ns.sh               print / upsert NS delegation in the parent zone
```

## State

- S3 bucket `tfstate-<account_id>-<region>`, created by `scripts/bootstrap-state-bucket.sh`.
- `use_lockfile = true`: S3 native locking (Terraform >= 1.10), no DynamoDB.
- The bucket name is never committed; `scripts/tf.sh` passes it with `-backend-config`.
- Key = stack path, e.g. `accounts/personal/ap-south-1/eks-dev-aps1-01/terraform.tfstate`.

## Usage (Mac)

```bash
scripts/bootstrap-state-bucket.sh
scripts/tf.sh _global/dns apply
scripts/delegate-ns.sh                    # add the NS record at the parent zone
scripts/tf.sh _global/github-oidc apply
scripts/tf.sh accounts/personal/ap-south-1/eks-dev-aps1-01 apply
scripts/tf.sh accounts/personal/ap-south-1/eks-dev-aps1-01 output -json
```

Values that must never be in Git come from the environment:

| Variable | Default in `tf.sh` | CI source |
|---|---|---|
| `TF_VAR_endpoint_public_access_cidrs` | your public IP `/32` | repo variable `EKS_PUBLIC_ACCESS_CIDRS` |
| `TF_VAR_cluster_admin_arns` | the role/user you are using | repo variable `CLUSTER_ADMIN_ARNS` |

Pin both (export them) once CI is in use; otherwise local and CI runs fight over the values.

## Hand-off to GitOps

The cluster stack outputs `account_id`, `region`, `cluster_name`, `profile`, `azs`, `vpc_id`,
`efs_id`, `target_group_arn` and `domain`. In the GitOps repo:

```bash
scripts/new-cluster.sh eks-dev-aps1-01 \
  --from-terraform ../aws-infrastructure-stackholder/accounts/personal/ap-south-1/eks-dev-aps1-01
```

## CI

`.github/workflows/terraform.yml`:
- **PR**: `terraform plan` for every changed stack (OIDC role `github-actions-terraform-plan`),
  posted/updated as a PR comment.
- **merge to main**: `terraform apply` per changed stack, one at a time, in GitHub environment
  **`apply`** (required reviewers) with role `github-actions-terraform-apply`.

Repository settings: variables `AWS_ACCOUNT_ID`, `EKS_PUBLIC_ACCESS_CIDRS`, `CLUSTER_ADMIN_ARNS`;
secret `MODULES_READ_TOKEN` (fine-grained PAT, read-only on `terraform-aws-modules`);
environment `apply` restricted to `main` with a required reviewer.

## Adding a cluster

Copy `accounts/personal/ap-south-1/eks-dev-aps1-01` to e.g. `eks-prod-aps1-01`, change
`cluster_name` and CIDRs in `terraform.tfvars`. The profile is parsed from the name; `prod`
gets one NAT gateway per AZ.
