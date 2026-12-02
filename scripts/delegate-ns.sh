#!/usr/bin/env bash
# Prints (and optionally creates) the NS delegation for aws.cloudcortex.in in the parent zone.
#   scripts/delegate-ns.sh            -> print the 4 name servers to add at your DNS provider
#   scripts/delegate-ns.sh --route53  -> parent zone cloudcortex.in is in this AWS account: UPSERT NS
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CHILD="$("$ROOT/scripts/tf.sh" _global/dns output -raw zone_name)"
CHILD="${CHILD%.}"
PARENT="${CHILD#*.}"
# bash 3.2 (macOS) compatible: no mapfile
NS=()
while IFS= read -r line; do NS+=("$line"); done < <(
  "$ROOT/scripts/tf.sh" _global/dns output -json name_servers |
  python3 -c 'import json,sys;[print(x) for x in json.load(sys.stdin)]')

echo "Delegate ${CHILD} from ${PARENT}:"
printf '  %s  NS  %s\n' "${CHILD}." "${NS[@]}"

if [[ "${1:-}" == "--route53" ]]; then
  PZ="$(aws route53 list-hosted-zones-by-name --dns-name "${PARENT}." \
        --query "HostedZones[?Name=='${PARENT}.' && Config.PrivateZone==\`false\`].Id | [0]" --output text)"
  [[ "$PZ" != "None" ]] || { echo "Parent zone ${PARENT} not found in this account" >&2; exit 1; }
  RRS=$(printf '{"Value":"%s"},' "${NS[@]}"); RRS="[${RRS%,}]"
  aws route53 change-resource-record-sets --hosted-zone-id "${PZ##*/}" --change-batch "{
    \"Changes\":[{\"Action\":\"UPSERT\",\"ResourceRecordSet\":{\"Name\":\"${CHILD}.\",\"Type\":\"NS\",\"TTL\":300,\"ResourceRecords\":${RRS}}}]}"
  echo "NS record upserted in ${PARENT}."
fi

echo "Check:  dig +short NS ${CHILD}"
