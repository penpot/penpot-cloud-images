# Penpot Single-Node for AWS: Customer Deployment Guide

## What this product deploys

Penpot Single-Node for AWS deploys Penpot in the customer's AWS account through an AMI and CloudFormation. The default configuration uses one EC2 instance, an Application Load Balancer for HTTPS, and local PostgreSQL and Valkey on the host.

This is a single-node deployment without application or database high availability. The customer manages the AWS account, network, DNS, access control, backups, and AWS infrastructure charges. The software price is USD 0.00.

## Prepare the required resources

Prepare these resources in the AWS Region where the product is offered:

- A VPC with DNS support and two public subnets in different Availability Zones.
- An EC2 key pair for host administration.
- A public hostname for Penpot.
- An ACM certificate in the same Region covering that hostname. The certificate must be issued before deployment.
- An SSM Parameter Store SecureString containing the Penpot secret key.
- The public IPv4 CIDR allowed to connect to SSH.

Keep SSH access restricted to trusted administrator addresses. Do not use 0.0.0.0/0 for SshCidr.

Create a random Penpot secret and save it as a SecureString. This example generates the value without placing it in shell history:

    AWS_REGION=eu-west-1
    PARAMETER_NAME=/penpot/penpot-production/secret-key
    aws ssm put-parameter \
      --region "$AWS_REGION" \
      --name "$PARAMETER_NAME" \
      --type SecureString \
      --value "$(openssl rand -hex 32)"

Use the parameter name, not its secret value, in CloudFormation. The instance role is scoped to the parameter supplied to the stack.

## Launch from AWS Marketplace

1. Open Penpot Single-Node for AWS in AWS Marketplace and select the version and Region to deploy.
2. Start the AMI with CloudFormation launch flow.
3. Select the VPC, the host subnet, the second subnet for the ALB, and the EC2 key pair.
4. Set AccessMode to https-alb.
5. Enter DomainName and the matching AcmCertificateArn.
6. Set SshCidr to the trusted administrator CIDR.
7. Set PenpotSecretKeySsmParameterName to the SSM SecureString parameter name.
8. Set PenpotVersion to the version selected in Marketplace.
9. Use the recommended defaults below unless the deployment has a documented requirement to change them.
10. Review the resources and AWS charges, then create the stack.

AWS Marketplace resolves the AmiId template parameter to the regional AMI associated with the selected product version.

## Recommended deployment values

| Parameter | Value | Notes |
|---|---|---|
| AmiId | Supplied by AWS Marketplace | Resolves to the product AMI in the selected Region. |
| InstanceType | t3.medium | Supported choices are t3.medium, t3.large, and t3.xlarge. |
| RootVolumeSize | 20 GiB or larger | The template default is 20 GiB. Increase it if the deployment needs more container storage. |
| AccessMode | https-alb | Exposes Penpot through HTTPS using the ALB. |
| PenpotPublicUri | Empty | The stack derives https://DomainName. |
| DeploymentMode | production | Default runtime mode for customer deployments. |
| DatabaseMode | local | Runs PostgreSQL on the Penpot host. |
| ValkeyMode | local | Runs Valkey on the Penpot host. |
| PenpotEnableSmtp | false | SMTP is optional and requires separate configuration. |
| PenpotSecretKeySsmParameterName | SSM parameter name | The parameter must be a SecureString in the same account and Region. |

External PostgreSQL, external Valkey, and SMTP configuration are advanced options and are outside this default procedure.

## Configure DNS and open Penpot

Wait for CloudFormation to finish and for the ALB target to become healthy. In the stack outputs, use LoadBalancerDnsName as the target for a DNS alias or CNAME for DomainName.

Open PenpotAccessUri in a browser after DNS has propagated. PenpotAccessHost is for host-level checks. The stack also returns InstanceId, PublicIp, PublicDnsName, and PenpotUrl. LoadBalancerDnsName is present for https-alb deployments.

## Updates, backups, and limitations

Follow the release-specific Penpot upgrade instructions before changing PenpotVersion. Back up the local PostgreSQL data and verify the backup before an upgrade or any operation that can replace the host. See the [in-place upgrade procedure](execution-guide.md#12-in-place-penpot-upgrade-through-cloudformation-and-ssm) for the supported upgrade process.

The default deployment has one application host and local database and cache services. It does not provide high availability. The customer is responsible for backups, recovery, patching, access control, DNS, and AWS costs.

Deleting the CloudFormation stack can remove its AWS resources and data volumes. Export or back up any data that must be retained before deleting the stack.

## Troubleshooting

- If the stack fails, inspect CloudFormation stack events and start with the first failed resource.
- If HTTPS fails, confirm the certificate is issued, covers DomainName, and is in the same Region as the ALB.
- If the hostname does not resolve, check that its DNS record points to LoadBalancerDnsName.
- If Penpot is not ready, check the ALB target health and the EC2 instance's Penpot service logs.
- If the instance cannot read the secret, confirm the SSM parameter name, account, Region, SecureString type, and instance role permissions.
- If SSH is unavailable, check the key pair and make sure the connecting address is allowed by SshCidr.

## References

- [AWS Marketplace architecture diagram](assets/marketplace-architecture.png)
- [AWS Marketplace listing information](marketplace-listing.md)
- [AWS Marketplace publication checklist](marketplace-publication-checklist.md)
- [AWS execution guide](execution-guide.md)
- [AWS Marketplace readiness](marketplace-readiness.md)
- [Penpot technical guide](https://help.penpot.app/technical-guide/getting-started/)
