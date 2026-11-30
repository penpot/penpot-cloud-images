# Cleanup Workflow

## Goal

Inspect AWS resources created by this repository and remove only disposable validation resources.

## Resource Lifecycle Tags

Repository resources use these tags:

- `Project=penpot-cloud-image-aws`
- `Repository=penpot-cloud-images`
- `Lifecycle=temporary` for disposable validation resources
- `Lifecycle=retained` for AMIs and snapshots intended to remain available

Packer builds default to `Lifecycle=retained`. The HTTPS end-to-end validation explicitly marks its AMI, snapshot, network, and CloudFormation stack as temporary.

## Resource Report

Use the report to inspect project resources in the selected account and region:

```bash
AWS_PROFILE=<profile> AWS_REGION=<region> \
  ./clouds/aws/scripts/resource-report.sh
```

The report includes lifecycle tags for instances, AMIs, and snapshots. It lists CloudFormation stacks for inspection; it does not delete them.

## Cleanup: Dry Run First

Cleanup is read-only by default. Set the account ID you expect to target and pass the exact temporary stack name when you want that stack included:

```bash
AWS_PROFILE="<profile>" \
EXPECTED_AWS_ACCOUNT_ID="<12-digit-account-id>" \
AWS_REGION="<region>" \
./clouds/aws/scripts/cleanup.sh \
  --stack-name <exact-temporary-stack-name>
```

Review the displayed AWS profile, account, region, stack names, and resource IDs. Without `--apply`, the script makes no changes.

## Apply The Reviewed Plan

After reviewing the dry-run output, repeat the command with `--apply`:

```bash
AWS_PROFILE="<profile>" \
EXPECTED_AWS_ACCOUNT_ID="<12-digit-account-id>" \
AWS_REGION="<region>" \
./clouds/aws/scripts/cleanup.sh \
  --stack-name <exact-temporary-stack-name> \
  --apply
```

The script checks the AWS account and requires the stack to carry the matching `Project`, `Repository`, and `Lifecycle=temporary` tags. It then asks you to type `DELETE <account-id> <region> penpot-cloud-image-aws` in an interactive terminal.

Orphan EC2 instances, AMIs, snapshots, and security groups are eligible only when all three ownership tags match. `Lifecycle=retained` assets are not selected. SSM parameters are removed only below `/penpot/<exact-stack-name>/` for stack names explicitly supplied with `--stack-name`.

If the HTTPS test network was created with `--create-network`, include its exact IDs by setting `HTTPS_TEST_VPC_ID`, both subnet IDs, the internet gateway ID, and route table ID. The script verifies the ownership tags and checks that the subnets belong to the specified VPC before proposing deletion. The end-to-end validation script normally removes this network itself.

## Safety Notes

- CloudFormation stacks are never found by a broad name search for deletion.
- `EXPECTED_AWS_ACCOUNT_ID` is required and must match the account returned by STS.
- `--apply` is required for changes, and the confirmation phrase must be typed interactively.
- Resources without `Lifecycle=temporary` are left alone. Review older untagged resources separately before deleting them.
- Do not change `PROJECT_TAG` or the account/region between reviewing a plan and applying it.
