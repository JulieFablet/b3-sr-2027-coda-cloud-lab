#!/usr/bin/env bash
# Runs one shell command on the TP11 server through Systems Manager Run Command
# and prints its output. Usage: ./ssm-run.sh "sudo ls -la /data"
set -uo pipefail
cd "$(dirname "$0")"

if [ $# -ne 1 ]; then
  echo "Usage : ./ssm-run.sh \"<commande>\"" >&2
  exit 1
fi

instance="$(terraform output -raw instance_id)"
params="$(jq -cn --arg c "$1" '{commands: [$c]}')"
id="$(aws ssm send-command --instance-ids "$instance" --document-name AWS-RunShellScript \
  --parameters "$params" --query Command.CommandId --output text)" || exit 1

aws ssm wait command-executed --command-id "$id" --instance-id "$instance" 2>/dev/null
aws ssm get-command-invocation --command-id "$id" --instance-id "$instance" \
  --query '[Status, StandardOutputContent, StandardErrorContent]' --output text
