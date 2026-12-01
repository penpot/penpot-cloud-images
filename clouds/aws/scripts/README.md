# AWS Scripts

Operational helper scripts for the current `AWS` delivery flow.

`resource-report.sh` and `cleanup.sh` use `PROJECT_TAG=penpot-cloud-image-aws` by default, but allow an override through `PROJECT_TAG`. Packer release images are tagged `Lifecycle=retained`; validation resources use `Lifecycle=temporary`.

## Scripts

- `resource-report.sh`
  Lists the AWS resources currently associated with this project, including stacks, instances, AMIs, snapshots, security groups, and matching `/penpot/` SSM parameters. If `HTTPS_TEST_VPC_ID` is set, it also shows the temporary HTTPS test network.

- `cleanup.sh`
  Shows a read-only plan by default. `--apply` is required to delete resources. It checks `EXPECTED_AWS_ACCOUNT_ID`, accepts only exact stack names tagged for this project as temporary, and only sweeps resources with `Project`, `Repository`, and `Lifecycle=temporary` tags. It scopes SSM deletion to `/penpot/<exact-stack-name>/` and verifies ownership tags on any supplied HTTPS test network IDs.

- `validate.sh`
  Runs lightweight static validation for the AWS delivery assets without creating resources.

- `validate-https-e2e.sh`
  Runs an end-to-end HTTPS validation flow. It can build a temporary AMI or validate an existing `AWS_AMI_ID`, creates a temporary SSM secret and `https-alb` stack, checks HTTPS with SNI, and cleans temporary resources on exit. `--keep-resources` preserves the successful stack and test network for browser checks and prints their IDs.
  An AMI passed through `AWS_AMI_ID` is never deregistered by this script; its lifecycle is managed separately from the temporary test stack.

The `AWS AMI Release` workflow runs this E2E check against the AMI it just built. Configure these GitHub repository variables:

- `E2E_KEY_NAME`: an existing EC2 key pair name in the target region
- `E2E_DOMAIN_NAME`: a hostname covered by the ACM certificate, such as `penpot-test.sancfc.es`
- `E2E_ACM_CERTIFICATE_ARN`: the issued ACM certificate ARN in the target region

The GitHub OIDC role must also allow the temporary network, EC2, CloudFormation, ALB, SSM, and IAM operations used by the CloudFormation template, including `iam:PassRole`. The E2E check uses `AWS_SSH_CIDR=127.0.0.1/32` because it does not require inbound SSH.

## Typical Usage

```bash
AWS_PROFILE=<profile> ./clouds/aws/scripts/resource-report.sh
AWS_PROFILE="<profile>" EXPECTED_AWS_ACCOUNT_ID="<12-digit-account-id>" \
  AWS_REGION="<region>" ./clouds/aws/scripts/cleanup.sh
bash ./clouds/aws/scripts/validate.sh
bash ./clouds/aws/scripts/validate.sh --help
AWS_PROFILE=<profile> bash ./clouds/aws/scripts/validate-https-e2e.sh --help
```
