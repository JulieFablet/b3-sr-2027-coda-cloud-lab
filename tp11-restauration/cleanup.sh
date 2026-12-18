#!/usr/bin/env bash
# Deletes everything created during TP11: the Terraform stack, then the volumes,
# snapshots and bucket created by hand (found through their tags and name).
set -uo pipefail
cd "$(dirname "$0")"
student="${TF_VAR_student:?TF_VAR_student est vide : lance source ~/.coda-env}"

terraform destroy -auto-approve

filters=(--filters "Name=tag:TP,Values=tp11" "Name=tag:Owner,Values=$student")
for v in $(aws ec2 describe-volumes "${filters[@]}" --query 'Volumes[].VolumeId' --output text); do
  aws ec2 wait volume-available --volume-ids "$v"
  aws ec2 delete-volume --volume-id "$v" && echo "Volume $v supprimé."
done
for s in $(aws ec2 describe-snapshots --owner-ids self "${filters[@]}" --query 'Snapshots[].SnapshotId' --output text); do
  aws ec2 delete-snapshot --snapshot-id "$s" && echo "Snapshot $s supprimé."
done

bucket="codashop-$student-restore-$(aws sts get-caller-identity --query Account --output text)"
if aws s3api head-bucket --bucket "$bucket" 2>/dev/null; then
  ../scripts/rm-bucket.sh "$bucket"
fi
