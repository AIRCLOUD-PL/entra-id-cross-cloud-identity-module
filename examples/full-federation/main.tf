# Full Federation Example
# Creates Entra ID groups and federates them into both AWS (SAML 2.0 identity provider + IAM
# roles) and GCP (Workload Identity Federation, SAML-based). The metadata/ID values below are
# placeholders for `terraform validate` purposes only — see README "Prerequisites" for how to
# obtain the real SAML federation metadata XML and register the enterprise applications in the
# Entra ID portal before applying this against real infrastructure.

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

# Placeholder SAML federation metadata, shaped like a real Entra ID export but with no real
# certificate or tenant data. Replace with the XML exported from the Entra ID portal.
locals {
  placeholder_saml_metadata = <<-EOT
    <?xml version="1.0" encoding="UTF-8"?>
    <EntityDescriptor xmlns="urn:oasis:names:tc:SAML:2.0:metadata" entityID="https://sts.windows.net/00000000-0000-0000-0000-000000000000/">
      <IDPSSODescriptor protocolSupportEnumeration="urn:oasis:names:tc:SAML:2.0:protocol">
        <KeyDescriptor use="signing">
          <ds:KeyInfo xmlns:ds="http://www.w3.org/2000/09/xmldsig#">
            <ds:X509Data>
              <ds:X509Certificate>PLACEHOLDER_CERTIFICATE_NOT_REAL</ds:X509Certificate>
            </ds:X509Data>
          </ds:KeyInfo>
        </KeyDescriptor>
        <SingleSignOnService Binding="urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST" Location="https://login.microsoftonline.com/00000000-0000-0000-0000-000000000000/saml2"/>
      </IDPSSODescriptor>
    </EntityDescriptor>
  EOT
}

module "identity" {
  source = "../../"

  roles = {
    "platform-admins" = {
      display_name = "platform-admins"
      description  = "Full platform administration access across clouds"
    }
    "billing-readonly" = {
      display_name = "billing-readonly"
      description  = "Read-only access to billing and cost data"
    }
  }

  # --- AWS federation ---
  enable_aws_federation      = true
  aws_region                 = "eu-west-1"
  aws_saml_metadata_document = local.placeholder_saml_metadata

  aws_role_role_mappings = {
    "platform-admins" = {
      iam_role_name       = "entra-platform-admins"
      managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    }
    "billing-readonly" = {
      iam_role_name       = "entra-billing-readonly"
      managed_policy_arns = ["arn:aws:iam::aws:policy/job-function/Billing"]
    }
  }

  # --- GCP federation ---
  enable_gcp_federation                   = true
  gcp_project_id                          = "example-project-id"
  gcp_workload_identity_pool_id           = "entra-id-cross-cloud-pool"
  gcp_workload_identity_pool_display_name = "Entra ID cross-cloud identity"
  gcp_saml_idp_metadata_xml               = local.placeholder_saml_metadata

  gcp_role_bindings = {
    "platform-admins" = {
      project_role = "roles/owner"
    }
    "billing-readonly" = {
      project_role = "roles/viewer"
    }
  }
}

output "group_ids" {
  description = "Entra ID group object IDs, keyed by role name"
  value       = module.identity.group_ids
}

output "aws_iam_role_arns" {
  description = "AWS IAM role ARNs, keyed by role name"
  value       = module.identity.aws_iam_role_arns
}

output "gcp_workload_identity_pool_name" {
  description = "GCP Workload Identity Pool full resource name"
  value       = module.identity.gcp_workload_identity_pool_name
}
