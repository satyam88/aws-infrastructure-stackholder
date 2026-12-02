#!/usr/bin/env bash
# Thin Terraform wrapper: one state per stack, bucket derived from the account ID.
#
#   scripts/tf.sh <stack-dir> init|plan|apply|destroy|output|<any terraform subcommand> [args...]
#
# Examples:
#   scripts/tf.sh _global/dns apply
#   scripts/tf.sh accounts/personal/ap-south-1/eks-dev-aps1-01 plan
#   scripts/tf.sh accounts/personal/ap-south-1/eks-dev-aps1-01 output -json
#
# Values that must never be committed come from the environment:
#   TF_VAR_endpoint_public_access_cidrs  default: your current public IP /32
#   TF_VAR_cluster_admin_arns            default: the IAM role/user you are using now
set -euo pipefail

usage() { sed -n '2,15p' "$0"; exit 1; }
[[ $# -ge 2 ]] || usage

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STACK="${1%/}"; shift
CMD="$1"; shift
DIR="$ROOT/$STACK"
[[ -d "$DIR" ]] || { echo "No such stack: $STACK" >&2; exit 1; }

REGION="${AWS_REGION:-ap-south-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
export TF_VAR_state_bucket_name="tfstate-${ACCOUNT_ID}-${REGION}"

if [[ "$STACK" == accounts/* ]]; then
  if [[ -z "${TF_VAR_endpoint_public_access_cidrs:-}" ]]; then
    MYIP="$(curl -fsS https://checkip.amazonaws.com | tr -d '[:space:]')"
    export TF_VAR_endpoint_public_access_cidrs="[\"${MYIP}/32\"]"
    echo ">> endpoint_public_access_cidrs = ${TF_VAR_endpoint_public_access_cidrs} (detected; export it to pin)" >&2
  fi
  if [[ -z "${TF_VAR_cluster_admin_arns:-}" ]]; then
    CALLER="$(aws sts get-caller-identity --query Arn --output text)"
    if [[ "$CALLER" == *":assumed-role/"* ]]; then
      ROLE_NAME="$(cut -d/ -f2 <<<"$CALLER")"
      PRINCIPAL="$(aws iam get-role --role-name "$ROLE_NAME" --query Role.Arn --output text)"
    else
      PRINCIPAL="$CALLER"
    fi
    export TF_VAR_cluster_admin_arns="[\"${PRINCIPAL}\"]"
    echo ">> cluster_admin_arns = ${TF_VAR_cluster_admin_arns} (detected; export it to pin)" >&2
  fi
fi

if [[ "$CMD" == "init" ]]; then
  exec terraform -chdir="$DIR" init -input=false -reconfigure \
    -backend-config="bucket=${TF_VAR_state_bucket_name}" "$@"
fi
if [[ ! -d "$DIR/.terraform" ]]; then
  terraform -chdir="$DIR" init -input=false -reconfigure \
    -backend-config="bucket=${TF_VAR_state_bucket_name}" >&2
fi

exec terraform -chdir="$DIR" "$CMD" "$@"
