# AWS Marketplace Listing Information

## Product configuration

- Product name: Penpot Single-Node for AWS
- Product type: AMI-based
- Delivery method: AMI with CloudFormation
- Default access path: HTTPS through an Application Load Balancer
- Pricing: Free; software price USD 0.00. Customers pay AWS infrastructure charges.

## Product description

### Short description

Deploy Penpot in your AWS account using a prebuilt AMI and CloudFormation, with HTTPS through an Application Load Balancer and a guided single-node setup.

### Long description

Penpot Single-Node for AWS provides a straightforward way to deploy a self-hosted Penpot environment in your AWS account using an Amazon Machine Image (AMI) and AWS CloudFormation.

The default deployment path provides HTTPS through an Application Load Balancer, uses a customer-managed domain, and stores the Penpot secret in AWS Systems Manager Parameter Store.

The deployment runs Penpot, PostgreSQL, and Valkey on a single EC2 host. It is designed for evaluation, internal collaboration, and controlled team usage. It does not provide application or database high availability.

Customers can configure external database, cache, and SMTP services through the CloudFormation template's advanced parameters.

### Highlights

- Deploy Penpot in your own AWS account through CloudFormation.
- Use HTTPS with an Application Load Balancer and ACM certificate.
- Keep the Penpot secret in SSM Parameter Store SecureString.

## Categories and search keywords

Select the closest available categories in the AWS Marketplace product form:

- Business Applications: Collaboration & Productivity.
- DevOps: Application Development.

Use these three search keywords:

- UI/UX design
- prototyping
- self-hosted design

## Support and pricing

- Support contact: support@penpot.app
- Support scope: general product and self-hosting questions through the listed email.
- No paid support plan or response-time SLA is included.
- Software price: USD 0.00.
- Customers pay for AWS infrastructure, including EC2, EBS, and the Application Load Balancer.

## Customer setup and delivery details

- Customer setup instructions: [Penpot Single-Node for AWS Customer Deployment Guide](marketplace-customer-guide.md)
- CloudFormation template: ../cloudformation/penpot-single-node.yaml
- Architecture diagram: assets/marketplace-architecture.png
- AMI parameter: AmiId
- Recommended instance type: t3.medium
- Default customer path: https-alb, production, local PostgreSQL, local Valkey
