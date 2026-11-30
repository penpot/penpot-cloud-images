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
  Runs a temporary end-to-end HTTPS validation flow: build AMI, create SSM secret, deploy `https-alb`, smoke test HTTPS with SNI against the ALB, and clean up all temporary resources on exit.

## Typical Usage

```bash
AWS_PROFILE=<profile> ./clouds/aws/scripts/resource-report.sh
AWS_PROFILE="<profile>" EXPECTED_AWS_ACCOUNT_ID="<12-digit-account-id>" \
  AWS_REGION="<region>" ./clouds/aws/scripts/cleanup.sh
bash ./clouds/aws/scripts/validate.sh
bash ./clouds/aws/scripts/validate.sh --help
AWS_PROFILE=<profile> bash ./clouds/aws/scripts/validate-https-e2e.sh --help
```
