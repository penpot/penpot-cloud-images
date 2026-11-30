# AWS

AWS-specific assets for building and deploying Penpot in AWS.

## Directory Layout

- [packer/](packer/): `Packer` templates for building the AWS machine image
- [cloudformation/](cloudformation/): `CloudFormation` templates for deploying the image
- [scripts/](scripts/): operational helper scripts for validation, reporting, cleanup, and release helpers
- [docs/](docs/): AWS-specific execution and operational documentation

## Main Files

- [single-node.pkr.hcl](packer/single-node.pkr.hcl): main `Packer` template for the AWS image build
- [penpot-single-node.yaml](cloudformation/penpot-single-node.yaml): main `CloudFormation` template for the current deployment flow
- [validate.sh](scripts/validate.sh): lightweight validation entry point for the AWS assets
- [validate-https-e2e.sh](scripts/validate-https-e2e.sh): end-to-end `HTTPS` validation entry point with temporary resource cleanup

## Documentation

- [Execution Guide](docs/execution-guide.md)
- [MCP Support](docs/mcp-support.md)
- [Cleanup Checklist](docs/cleanup-checklist.md)
- [Commands Cheatsheet](docs/commands-cheatsheet.md)
- [Marketplace Readiness](docs/marketplace-readiness.md)
- [Marketplace Listing Information](docs/marketplace-listing.md)
- [Customer Deployment Guide](docs/marketplace-customer-guide.md)
- [Marketplace Publication Checklist](docs/marketplace-publication-checklist.md)
