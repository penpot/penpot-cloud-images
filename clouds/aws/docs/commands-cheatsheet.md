# AWS Commands Cheatsheet

Reference commands used during `single-node` testing.

These commands are intended for:

- inspection
- validation
- table output when useful
- low-cost queries where possible

Use with your own values:

```bash
AWS_PROFILE=<profile>
AWS_REGION=<region>
```

## Caller Identity

```bash
AWS_PROFILE=<profile> aws sts get-caller-identity
```

## Key Pairs

```bash
AWS_PROFILE=<profile> aws ec2 describe-key-pairs \
  --region <region> \
  --query 'KeyPairs[].KeyName' \
  --output table
```

## VPCs

```bash
AWS_PROFILE=<profile> aws ec2 describe-vpcs \
  --region <region> \
  --query 'Vpcs[].{VpcId:VpcId,Cidr:CidrBlock,IsDefault:IsDefault,Name:Tags[?Key==`Name`]|[0].Value}' \
  --output table
```

## Subnets

```bash
AWS_PROFILE=<profile> aws ec2 describe-subnets \
  --region <region> \
  --query 'Subnets[].{SubnetId:SubnetId,VpcId:VpcId,Az:AvailabilityZone,Cidr:CidrBlock,MapPublicIpOnLaunch:MapPublicIpOnLaunch,Name:Tags[?Key==`Name`]|[0].Value}' \
  --output table
```

## One Subnet

```bash
AWS_PROFILE=<profile> aws ec2 describe-subnets \
  --region <region> \
  --subnet-ids <subnet-id> \
  --query 'Subnets[].{SubnetId:SubnetId,MapPublicIpOnLaunch:MapPublicIpOnLaunch,AvailableIpAddressCount:AvailableIpAddressCount,VpcId:VpcId,Az:AvailabilityZone}' \
  --output table
```

## Route Tables For One Subnet

```bash
AWS_PROFILE=<profile> aws ec2 describe-route-tables \
  --region <region> \
  --filters Name=association.subnet-id,Values=<subnet-id> \
  --query 'RouteTables[].{RouteTableId:RouteTableId,Routes[].{Dest:DestinationCidrBlock,GatewayId:GatewayId,NatGatewayId:NatGatewayId,State:State}}' \
  --output table
```

## Internet Gateways For One VPC

```bash
AWS_PROFILE=<profile> aws ec2 describe-internet-gateways \
  --region <region> \
  --filters Name=attachment.vpc-id,Values=<vpc-id> \
  --query 'InternetGateways[].{InternetGatewayId:InternetGatewayId,Attachments:Attachments}' \
  --output table
```

## CloudFormation Stacks

```bash
AWS_PROFILE=<profile> aws cloudformation list-stacks \
  --region <region> \
  --stack-status-filter CREATE_IN_PROGRESS CREATE_COMPLETE UPDATE_IN_PROGRESS UPDATE_COMPLETE DELETE_FAILED ROLLBACK_COMPLETE ROLLBACK_FAILED \
  --output table
```

## CloudFormation Resources For One Stack

```bash
AWS_PROFILE=<profile> aws cloudformation describe-stack-resources \
  --region <region> \
  --stack-name <stack-name> \
  --output table
```

## Project Resource Report

```bash
AWS_PROFILE=<profile> ./clouds/aws/scripts/resource-report.sh
```

## Project Cleanup

Start with a read-only plan. The script requires the expected account ID and does not delete anything unless rerun with `--apply` and its confirmation phrase is typed interactively.

```bash
AWS_PROFILE="<profile>" EXPECTED_AWS_ACCOUNT_ID="<12-digit-account-id>" \
  AWS_REGION="<region>" ./clouds/aws/scripts/cleanup.sh \
  --stack-name <exact-temporary-stack-name>
```

Review the listed account, region, stacks, and resource IDs. Then rerun with `--apply` to clean them.

## HTTPS End-To-End Validation

```bash
AWS_PROFILE=<profile> bash ./clouds/aws/scripts/validate-https-e2e.sh --create-network
```

## SSM SecureString Secret

```bash
AWS_PROFILE=<profile> aws ssm put-parameter \
  --region <region> \
  --name /penpot/<stack-name>/secret-key \
  --type SecureString \
  --value "$(openssl rand -hex 32)"
```

## Packer Build

```bash
AWS_PROFILE=<profile> packer build \
  -var "aws_region=<region>" \
  -var "vpc_id=<vpc-id>" \
  -var "subnet_id=<subnet-id>" \
  clouds/aws/packer/single-node.pkr.hcl
```

## Packer Build With Variant

<details>
<summary>Show command</summary>

```bash
AWS_PROFILE=<profile> packer build \
  -var "aws_region=<region>" \
  -var "release_version=<real-penpot-version>" \
  -var "build_variant=<variant>" \
  -var "vpc_id=<vpc-id>" \
  -var "subnet_id=<subnet-id>" \
  clouds/aws/packer/single-node.pkr.hcl
```

</details>

## In-Place Penpot Upgrade Through CloudFormation

<details>
<summary>Show command</summary>

```bash
AWS_PROFILE=<profile> aws cloudformation update-stack \
  --region <region> \
  --stack-name <stack-name> \
  --template-body file://clouds/aws/cloudformation/penpot-single-node.yaml \
  --capabilities CAPABILITY_IAM \
  --parameters \
    ParameterKey=AmiId,UsePreviousValue=true \
    ParameterKey=InstanceType,UsePreviousValue=true \
    ParameterKey=RootVolumeSize,UsePreviousValue=true \
    ParameterKey=KeyName,UsePreviousValue=true \
    ParameterKey=VpcId,UsePreviousValue=true \
    ParameterKey=SubnetId,UsePreviousValue=true \
    ParameterKey=LoadBalancerSubnetId,UsePreviousValue=true \
    ParameterKey=SshCidr,UsePreviousValue=true \
    ParameterKey=AccessMode,UsePreviousValue=true \
    ParameterKey=PenpotPublicUri,UsePreviousValue=true \
    ParameterKey=PenpotSecretKey,UsePreviousValue=true \
    ParameterKey=PenpotVersion,ParameterValue=<new-version> \
    ParameterKey=DeploymentMode,UsePreviousValue=true \
    ParameterKey=DatabaseMode,UsePreviousValue=true \
    ParameterKey=DomainName,UsePreviousValue=true \
    ParameterKey=AcmCertificateArn,UsePreviousValue=true \
    ParameterKey=ExternalDatabaseHost,UsePreviousValue=true \
    ParameterKey=ExternalDatabasePort,UsePreviousValue=true \
    ParameterKey=ExternalDatabaseName,UsePreviousValue=true \
    ParameterKey=ExternalDatabaseUsername,UsePreviousValue=true \
    ParameterKey=ExternalDatabasePassword,UsePreviousValue=true \
    ParameterKey=PenpotEnableSmtp,UsePreviousValue=true \
    ParameterKey=PenpotSmtpDefaultFrom,UsePreviousValue=true \
    ParameterKey=PenpotSmtpDefaultReplyTo,UsePreviousValue=true \
    ParameterKey=PenpotSmtpHost,UsePreviousValue=true \
    ParameterKey=PenpotSmtpPort,UsePreviousValue=true \
    ParameterKey=PenpotSmtpUsername,UsePreviousValue=true \
    ParameterKey=PenpotSmtpPassword,UsePreviousValue=true \
    ParameterKey=PenpotSmtpTls,UsePreviousValue=true \
    ParameterKey=PenpotSmtpSsl,UsePreviousValue=true
```

</details>

## Direct Manual Upgrade On The Instance

<details>
<summary>Show command</summary>

```bash
ssh -i <key>.pem ec2-user@<host>
sudo /opt/penpot/bin/upgrade-penpot.sh <version>
```

</details>
