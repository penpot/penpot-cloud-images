#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  AWS_PROFILE=<profile> EXPECTED_AWS_ACCOUNT_ID=<12-digit-id> \
    ./clouds/aws/scripts/cleanup.sh [--region <region>] [--stack-name <exact-name> ...] [--apply]

The default is a read-only dry run. Cleanup only targets:
  - explicitly named CloudFormation stacks tagged with this Project, Repository,
    and Lifecycle=temporary
  - EC2 instances, AMIs, snapshots, and security groups tagged likewise
  - SSM parameters under /penpot/<explicit-stack-name>/
  - explicitly supplied HTTPS test network IDs whose resources have the same tags

Use --apply to request deletion. The script then asks you to type the account,
region, and project confirmation string shown in the plan.

Required:
  AWS_PROFILE
  EXPECTED_AWS_ACCOUNT_ID

Optional environment:
  AWS_REGION       Defaults to eu-west-1
  PROJECT_TAG      Defaults to penpot-cloud-image-aws
  HTTPS_TEST_VPC_ID, HTTPS_TEST_SUBNET_ID_A/B, HTTPS_TEST_IGW_ID,
  HTTPS_TEST_ROUTE_TABLE_ID (network resources must carry temporary ownership tags)
EOF
}

PROFILE="${AWS_PROFILE:-}"
REGION="${AWS_REGION:-eu-west-1}"
PROJECT_TAG="${PROJECT_TAG:-penpot-cloud-image-aws}"
REPOSITORY_TAG="penpot-cloud-images"
EXPECTED_AWS_ACCOUNT_ID="${EXPECTED_AWS_ACCOUNT_ID:-}"
APPLY=false
STACK_NAMES=()

while (($#)); do
  case "$1" in
    --help|-h)
      usage
      exit 0
      ;;
    --apply)
      APPLY=true
      shift
      ;;
    --profile)
      [[ -n "${2:-}" ]] || { echo "--profile requires a value" >&2; exit 1; }
      PROFILE="$2"
      shift 2
      ;;
    --region)
      [[ -n "${2:-}" ]] || { echo "--region requires a value" >&2; exit 1; }
      REGION="$2"
      shift 2
      ;;
    --stack-name)
      [[ -n "${2:-}" ]] || { echo "--stack-name requires an exact stack name" >&2; exit 1; }
      STACK_NAMES+=("$2")
      shift 2
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

[[ -n "$PROFILE" ]] || { echo "Set AWS_PROFILE to the AWS profile to inspect." >&2; exit 1; }
[[ "$EXPECTED_AWS_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || {
  echo "Set EXPECTED_AWS_ACCOUNT_ID to the expected 12-digit AWS account ID." >&2
  exit 1
}

aws_cmd() {
  aws --profile "$PROFILE" --region "$REGION" "$@"
}

actual_account_id="$(aws_cmd sts get-caller-identity --query Account --output text)"
if [[ "$actual_account_id" != "$EXPECTED_AWS_ACCOUNT_ID" ]]; then
  echo "Refusing cleanup: expected account ${EXPECTED_AWS_ACCOUNT_ID}, got ${actual_account_id}." >&2
  exit 1
fi

query_list() {
  local result
  result="$(aws_cmd "$@" --output text)"
  if [[ -n "$result" && "$result" != "None" ]]; then
    tr '\t' '\n' <<<"$result" | awk 'NF && $0 != "None"'
  fi
}

stack_tag() {
  local stack_name="$1" key="$2"
  aws_cmd cloudformation describe-stacks \
    --stack-name "$stack_name" \
    --query "Stacks[0].Tags[?Key=='${key}'].Value | [0]" \
    --output text
}

validate_stack() {
  local stack_name="$1" actual_name tag_value key expected
  actual_name="$(aws_cmd cloudformation describe-stacks --stack-name "$stack_name" --query 'Stacks[0].StackName' --output text)"
  [[ "$actual_name" == "$stack_name" ]] || {
    echo "Refusing stack name mismatch: requested ${stack_name}, AWS returned ${actual_name}." >&2
    return 1
  }
  for key in Project Repository Lifecycle; do
    case "$key" in
      Project) expected="$PROJECT_TAG" ;;
      Repository) expected="$REPOSITORY_TAG" ;;
      Lifecycle) expected="temporary" ;;
    esac
    tag_value="$(stack_tag "$stack_name" "$key")"
    [[ "$tag_value" == "$expected" ]] || {
      echo "Refusing stack ${stack_name}: expected tag ${key}=${expected}, found ${tag_value}." >&2
      return 1
    }
  done
}

resource_tag() {
  local resource_type="$1" resource_id="$2" key="$3"
  case "$resource_type" in
    vpc)
      aws_cmd ec2 describe-vpcs --vpc-ids "$resource_id" --query "Vpcs[0].Tags[?Key=='${key}'].Value | [0]" --output text
      ;;
    subnet)
      aws_cmd ec2 describe-subnets --subnet-ids "$resource_id" --query "Subnets[0].Tags[?Key=='${key}'].Value | [0]" --output text
      ;;
    internet-gateway)
      aws_cmd ec2 describe-internet-gateways --internet-gateway-ids "$resource_id" --query "InternetGateways[0].Tags[?Key=='${key}'].Value | [0]" --output text
      ;;
    route-table)
      aws_cmd ec2 describe-route-tables --route-table-ids "$resource_id" --query "RouteTables[0].Tags[?Key=='${key}'].Value | [0]" --output text
      ;;
  esac
}

validate_temporary_network_resource() {
  local resource_type="$1" resource_id="$2" key expected actual
  [[ -n "$resource_id" ]] || return 0
  for key in Project Repository Lifecycle; do
    case "$key" in
      Project) expected="$PROJECT_TAG" ;;
      Repository) expected="$REPOSITORY_TAG" ;;
      Lifecycle) expected="temporary" ;;
    esac
    actual="$(resource_tag "$resource_type" "$resource_id" "$key")"
    [[ "$actual" == "$expected" ]] || {
      echo "Refusing network cleanup for ${resource_id}: expected ${key}=${expected}, found ${actual}." >&2
      return 1
    }
  done
}

TEMP_FILTERS=(
  "Name=tag:Project,Values=${PROJECT_TAG}"
  "Name=tag:Repository,Values=${REPOSITORY_TAG}"
  "Name=tag:Lifecycle,Values=temporary"
)

for stack_name in "${STACK_NAMES[@]}"; do
  validate_stack "$stack_name"
done

if [[ -n "${HTTPS_TEST_VPC_ID:-}" ]]; then
  validate_temporary_network_resource vpc "$HTTPS_TEST_VPC_ID"
  for subnet_id in "${HTTPS_TEST_SUBNET_ID_A:-}" "${HTTPS_TEST_SUBNET_ID_B:-}"; do
    validate_temporary_network_resource subnet "$subnet_id"
    if [[ -n "$subnet_id" ]]; then
      subnet_vpc="$(aws_cmd ec2 describe-subnets --subnet-ids "$subnet_id" --query 'Subnets[0].VpcId' --output text)"
      [[ "$subnet_vpc" == "$HTTPS_TEST_VPC_ID" ]] || { echo "Refusing subnet ${subnet_id}: it is not in ${HTTPS_TEST_VPC_ID}." >&2; exit 1; }
    fi
  done
  validate_temporary_network_resource internet-gateway "${HTTPS_TEST_IGW_ID:-}"
  if [[ -n "${HTTPS_TEST_IGW_ID:-}" ]]; then
    internet_gateway_vpc="$(aws_cmd ec2 describe-internet-gateways --internet-gateway-ids "$HTTPS_TEST_IGW_ID" --query 'InternetGateways[0].Attachments[?VpcId!=`null`].VpcId | [0]' --output text)"
    [[ "$internet_gateway_vpc" == "$HTTPS_TEST_VPC_ID" ]] || { echo "Refusing internet gateway ${HTTPS_TEST_IGW_ID}: it is not attached to ${HTTPS_TEST_VPC_ID}." >&2; exit 1; }
  fi
  validate_temporary_network_resource route-table "${HTTPS_TEST_ROUTE_TABLE_ID:-}"
  if [[ -n "${HTTPS_TEST_ROUTE_TABLE_ID:-}" ]]; then
    route_table_vpc="$(aws_cmd ec2 describe-route-tables --route-table-ids "$HTTPS_TEST_ROUTE_TABLE_ID" --query 'RouteTables[0].VpcId' --output text)"
    [[ "$route_table_vpc" == "$HTTPS_TEST_VPC_ID" ]] || { echo "Refusing route table ${HTTPS_TEST_ROUTE_TABLE_ID}: it is not in ${HTTPS_TEST_VPC_ID}." >&2; exit 1; }
  fi
elif [[ -n "${HTTPS_TEST_SUBNET_ID_A:-}${HTTPS_TEST_SUBNET_ID_B:-}${HTTPS_TEST_IGW_ID:-}${HTTPS_TEST_ROUTE_TABLE_ID:-}" ]]; then
  echo "Set HTTPS_TEST_VPC_ID when specifying any HTTPS test network resource ID." >&2
  exit 1
fi
if [[ -n "${HTTPS_TEST_VPC_ID:-}" && ( -z "${HTTPS_TEST_SUBNET_ID_A:-}" || -z "${HTTPS_TEST_SUBNET_ID_B:-}" || -z "${HTTPS_TEST_IGW_ID:-}" || -z "${HTTPS_TEST_ROUTE_TABLE_ID:-}" ) ]]; then
  echo "For network cleanup, provide the VPC, both subnets, internet gateway, and route table IDs." >&2
  exit 1
fi

stack_parameter_names=()
for stack_name in "${STACK_NAMES[@]}"; do
  parameter_path="${SSM_PARAMETER_PREFIX:-/penpot/}"
  parameter_path="${parameter_path%/}/${stack_name}/"
  parameter_text="$(query_list ssm get-parameters-by-path --path "$parameter_path" --recursive --query 'Parameters[].Name')"
  while IFS= read -r parameter_name; do
    [[ -n "$parameter_name" ]] && stack_parameter_names+=("$parameter_name")
  done <<<"$parameter_text"
done

echo "AWS cleanup plan (read-only until --apply):"
echo "  Profile: ${PROFILE}"
echo "  Account: ${actual_account_id}"
echo "  Region:  ${REGION}"
echo "  Project: ${PROJECT_TAG}"
echo "  Lifecycle filter: temporary"
printf '  Exact stacks to delete: %s\n' "${STACK_NAMES[*]:-(none)}"

print_plan() {
  local label="$1" values="$2"
  if [[ -z "$values" ]]; then
    printf '  %-22s %s\n' "$label:" '(none)'
  else
    printf '  %-22s\n' "$label:"
    while IFS= read -r value; do [[ -n "$value" ]] && printf '    %s\n' "$value"; done <<<"$values"
  fi
}

instance_ids_text="$(query_list ec2 describe-instances --filters "${TEMP_FILTERS[@]}" 'Name=instance-state-name,Values=pending,running,stopping,stopped' --query 'Reservations[].Instances[].InstanceId')"
ami_ids_text="$(query_list ec2 describe-images --owners self --filters "${TEMP_FILTERS[@]}" --query 'Images[].ImageId')"
snapshot_ids_text="$(query_list ec2 describe-snapshots --owner-ids self --filters "${TEMP_FILTERS[@]}" --query 'Snapshots[].SnapshotId')"
security_group_ids_text="$(query_list ec2 describe-security-groups --filters "${TEMP_FILTERS[@]}" --query 'SecurityGroups[].GroupId')"

print_plan 'Temporary EC2 instances' "$instance_ids_text"
print_plan 'Temporary AMIs' "$ami_ids_text"
print_plan 'Temporary snapshots' "$snapshot_ids_text"
print_plan 'Temporary security groups' "$security_group_ids_text"
print_plan 'Stack SSM parameters' "$(printf '%s\n' "${stack_parameter_names[@]:-}" | awk 'NF')"
if [[ -n "${HTTPS_TEST_VPC_ID:-}" ]]; then
  printf '  HTTPS test VPC:       %s\n' "$HTTPS_TEST_VPC_ID"
  printf '  HTTPS test subnets:   %s %s\n' "${HTTPS_TEST_SUBNET_ID_A:-}" "${HTTPS_TEST_SUBNET_ID_B:-}"
  printf '  HTTPS test IGW:       %s\n' "${HTTPS_TEST_IGW_ID:-}"
  printf '  HTTPS test route table: %s\n' "${HTTPS_TEST_ROUTE_TABLE_ID:-}"
fi

if [[ "$APPLY" != true ]]; then
  echo
  echo "Dry run only. Review the plan; pass --apply to request cleanup."
  exit 0
fi

confirmation="DELETE ${actual_account_id} ${REGION} ${PROJECT_TAG}"
if [[ ! -t 0 ]]; then
  echo "Refusing --apply without an interactive terminal." >&2
  exit 1
fi
echo
read -r -p "Type '${confirmation}' to continue: " typed_confirmation
if [[ "$typed_confirmation" != "$confirmation" ]]; then
  echo "Confirmation did not match. Nothing was deleted." >&2
  exit 1
fi

for stack_name in "${STACK_NAMES[@]}"; do
  echo "Deleting exact temporary stack: ${stack_name}"
  aws_cmd cloudformation delete-stack --stack-name "$stack_name"
  aws_cmd cloudformation wait stack-delete-complete --stack-name "$stack_name"
done

for parameter_name in "${stack_parameter_names[@]:-}"; do
  [[ -n "$parameter_name" ]] || continue
  echo "Deleting SSM parameter under the explicitly named stack: ${parameter_name}"
  aws_cmd ssm delete-parameter --name "$parameter_name"
done

# Re-query after deleting named stacks; stack-owned instances and security groups may already be gone.
instance_ids_text="$(query_list ec2 describe-instances --filters "${TEMP_FILTERS[@]}" 'Name=instance-state-name,Values=pending,running,stopping,stopped' --query 'Reservations[].Instances[].InstanceId')"
if [[ -n "$instance_ids_text" ]]; then
  mapfile -t instance_ids <<<"$instance_ids_text"
  echo "Terminating temporary instances: ${instance_ids[*]}"
  aws_cmd ec2 terminate-instances --instance-ids "${instance_ids[@]}" >/dev/null
  aws_cmd ec2 wait instance-terminated --instance-ids "${instance_ids[@]}"
fi

ami_ids_text="$(query_list ec2 describe-images --owners self --filters "${TEMP_FILTERS[@]}" --query 'Images[].ImageId')"
if [[ -n "$ami_ids_text" ]]; then
  mapfile -t ami_ids <<<"$ami_ids_text"
  for ami_id in "${ami_ids[@]}"; do
    echo "Deregistering temporary AMI: ${ami_id}"
    aws_cmd ec2 deregister-image --image-id "$ami_id" >/dev/null
  done
fi

snapshot_ids_text="$(query_list ec2 describe-snapshots --owner-ids self --filters "${TEMP_FILTERS[@]}" --query 'Snapshots[].SnapshotId')"
if [[ -n "$snapshot_ids_text" ]]; then
  mapfile -t snapshot_ids <<<"$snapshot_ids_text"
  referenced_snapshots_text="$(query_list ec2 describe-images --owners self --query 'Images[].BlockDeviceMappings[].Ebs.SnapshotId')"
  for snapshot_id in "${snapshot_ids[@]}"; do
    if grep -Fxq "$snapshot_id" <<<"$referenced_snapshots_text"; then
      echo "Keeping ${snapshot_id}: it is still referenced by an owned AMI."
      continue
    fi
    echo "Deleting temporary snapshot: ${snapshot_id}"
    aws_cmd ec2 delete-snapshot --snapshot-id "$snapshot_id"
  done
fi

security_group_ids_text="$(query_list ec2 describe-security-groups --filters "${TEMP_FILTERS[@]}" --query 'SecurityGroups[].GroupId')"
if [[ -n "$security_group_ids_text" ]]; then
  mapfile -t security_group_ids <<<"$security_group_ids_text"
  for security_group_id in "${security_group_ids[@]}"; do
    echo "Deleting temporary security group: ${security_group_id}"
    aws_cmd ec2 delete-security-group --group-id "$security_group_id"
  done
fi

if [[ -n "${HTTPS_TEST_VPC_ID:-}" ]]; then
  echo "Deleting explicitly identified temporary HTTPS network: ${HTTPS_TEST_VPC_ID}"
  if [[ -n "${HTTPS_TEST_ROUTE_TABLE_ID:-}" ]]; then
    for association_id in $(aws_cmd ec2 describe-route-tables --route-table-ids "$HTTPS_TEST_ROUTE_TABLE_ID" --query 'RouteTables[0].Associations[?Main==`false`].RouteTableAssociationId' --output text); do
      [[ -n "$association_id" && "$association_id" != "None" ]] && aws_cmd ec2 disassociate-route-table --association-id "$association_id"
    done
    gateway_id="$(aws_cmd ec2 describe-route-tables --route-table-ids "$HTTPS_TEST_ROUTE_TABLE_ID" --query 'RouteTables[0].Routes[?DestinationCidrBlock==`0.0.0.0/0`].GatewayId | [0]' --output text)"
    if [[ -n "$gateway_id" && "$gateway_id" != "None" ]]; then
      aws_cmd ec2 delete-route --route-table-id "$HTTPS_TEST_ROUTE_TABLE_ID" --destination-cidr-block 0.0.0.0/0
    fi
  fi
  for subnet_id in "${HTTPS_TEST_SUBNET_ID_A:-}" "${HTTPS_TEST_SUBNET_ID_B:-}"; do
    [[ -n "$subnet_id" ]] && aws_cmd ec2 delete-subnet --subnet-id "$subnet_id"
  done
  if [[ -n "${HTTPS_TEST_IGW_ID:-}" ]]; then
    aws_cmd ec2 detach-internet-gateway --internet-gateway-id "$HTTPS_TEST_IGW_ID" --vpc-id "$HTTPS_TEST_VPC_ID"
    aws_cmd ec2 delete-internet-gateway --internet-gateway-id "$HTTPS_TEST_IGW_ID"
  fi
  if [[ -n "${HTTPS_TEST_ROUTE_TABLE_ID:-}" ]]; then
    aws_cmd ec2 delete-route-table --route-table-id "$HTTPS_TEST_ROUTE_TABLE_ID"
  fi
  aws_cmd ec2 delete-vpc --vpc-id "$HTTPS_TEST_VPC_ID"
fi

echo "Cleanup completed for temporary resources in ${actual_account_id}/${REGION}."
