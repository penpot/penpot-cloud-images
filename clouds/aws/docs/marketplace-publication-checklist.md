# AWS Marketplace Publication Checklist

This checklist prepares the Penpot Single-Node for AWS AMI with CloudFormation package for an AWS Marketplace listing.

## Package assets

- [x] Product name, short description, long description, highlights, categories, keywords, price, and support contact are recorded in [marketplace-listing.md](marketplace-listing.md).
- [x] Customer deployment instructions are in [marketplace-customer-guide.md](marketplace-customer-guide.md).
- [x] The CloudFormation template is clouds/aws/cloudformation/penpot-single-node.yaml.
- [x] The AMI parameter is AmiId and resolves to the product version's regional Marketplace AMI.
- [x] The template's required parameters, recommended defaults, and seven stack outputs are documented in the customer guide and [execution guide](execution-guide.md).
- [x] An AWS architecture diagram for the default template is included at [marketplace-architecture.png](assets/marketplace-architecture.png), with the editable SVG source beside it.
- [x] The single-node topology and its lack of application/database high availability are stated in the listing and customer guide.
- [x] The HTTPS end-to-end deployment path passed with Penpot 2.19.5 on 30 November 2026. The temporary stack, AMI, snapshot, SSM parameter, and test network were removed.

## Prepare each product version

For each version intended for Marketplace:

1. Run the AWS Marketplace Source AMI Release workflow in us-east-1 and record its AMI ID.
2. Confirm the source AMI is owned by the Marketplace seller account and follows the seller's AMI naming convention.
3. Confirm the template uses the AmiId parameter for the EC2 ImageId and matches the Marketplace delivery configuration.
4. Upload the customer template and architecture diagram to the seller-controlled public S3 locations required by the Marketplace delivery flow.
5. Provide the AMI ingestion role ARN and configure the delivery option with the template parameter name AmiId.
6. Choose the Regions and supported EC2 instance types for the product version.
7. Use AWS Marketplace Test this version and confirm that its template and AMI validation pass.
8. Configure the free public offer, supported countries, EULA, refund policy, and support details in AWS Partner Central.
9. Review the listing preview and submit the product change request for AWS Marketplace review.

The temporary AMI used by the HTTPS end-to-end validation is deleted by the validation script and must never be used as a Marketplace source AMI.

## Release handoff record

Complete this record for each Marketplace release:

| Field | Value |
|---|---|
| Penpot version | Set for each release |
| Source AMI Region | us-east-1 |
| Source AMI ID | Record from the Marketplace Source AMI Release workflow |
| CloudFormation template | clouds/aws/cloudformation/penpot-single-node.yaml |
| AMI parameter name | AmiId |
| Template URL | Record the seller-controlled public S3 URL |
| Architecture diagram URL | Record the seller-controlled public S3 URL |
| Marketplace test request | Record the AWS Partner Central request |
| Release owner | Infrastructure |

## AWS references

- [Add CloudFormation templates to an AWS Marketplace product](https://docs.aws.amazon.com/marketplace/latest/userguide/cloudformation.html)
- [AMI product checklist](https://docs.aws.amazon.com/marketplace/latest/userguide/aws-marketplace-listing-checklist.html)
- [Submitting a product for publication](https://docs.aws.amazon.com/marketplace/latest/userguide/product-submission.html)
- [AWS Marketplace architecture icons](https://aws.amazon.com/architecture/icons/)
