# Basic Groups Example
# Creates Entra ID groups for a handful of logical roles, with no AWS/GCP federation.
# This is the minimum viable usage of the module: Azure-only, no AWS/GCP credentials required.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

provider "azuread" {}

module "identity" {
  source = "../../"

  roles = {
    "platform-admins" = {
      display_name = "platform-admins"
      description  = "Full platform administration access across clouds"
    }
    "billing-readonly" = {
      display_name      = "billing-readonly"
      description       = "Read-only access to billing and cost data"
      member_object_ids = ["00000000-0000-0000-0000-000000000001"]
    }
    "security-auditors" = {
      display_name = "security-auditors"
      description  = "Read-only security and compliance audit access"
    }
  }

  enable_aws_federation = false
  enable_gcp_federation = false
}

output "group_ids" {
  description = "Entra ID group object IDs, keyed by role name"
  value       = module.identity.group_ids
}
