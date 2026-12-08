# Entra ID Cross-Cloud Identity Module
# Manages Entra ID (Azure AD) groups as the central source of role-based access, with
# optional federation of those roles into AWS (SAML 2.0 identity provider + IAM roles) and
# GCP (Workload Identity Federation, SAML-based). Federation is opt-in via feature flags so
# the module is fully usable Azure-only.

# ---------------------------------------------------------------------------------------------
# Entra ID groups (always created, one per entry in var.roles)
# ---------------------------------------------------------------------------------------------

resource "azuread_group" "this" {
  for_each = var.roles

  display_name     = each.value.display_name
  description      = each.value.description
  security_enabled = true
  members          = toset(each.value.member_object_ids)
}

# ---------------------------------------------------------------------------------------------
# AWS federation (optional) — Entra ID enterprise app's SAML metadata registers a SAML identity
# provider in AWS; one IAM role per mapped Entra ID role trusts that provider via
# AssumeRoleWithSAML, so Entra ID group membership determines who can assume it.
# ---------------------------------------------------------------------------------------------

resource "aws_iam_saml_provider" "this" {
  count = var.enable_aws_federation ? 1 : 0

  name                   = "entra-id-sso"
  saml_metadata_document = var.aws_saml_metadata_document

  lifecycle {
    precondition {
      condition     = var.aws_saml_metadata_document != null
      error_message = "aws_saml_metadata_document must be set when enable_aws_federation = true. Export it from the Entra ID portal (Enterprise application > Single sign-on > Federation Metadata XML)."
    }
  }
}

resource "aws_iam_role" "this" {
  for_each = var.enable_aws_federation ? var.aws_role_role_mappings : {}

  name                 = each.value.iam_role_name
  permissions_boundary = each.value.permissions_boundary_arn
  managed_policy_arns  = each.value.managed_policy_arns

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Federated = aws_iam_saml_provider.this[0].arn }
        Action    = "sts:AssumeRoleWithSAML"
        Condition = {
          StringEquals = {
            "SAML:aud" = "https://signin.aws.amazon.com/saml"
          }
        }
      }
    ]
  })
}

# ---------------------------------------------------------------------------------------------
# GCP federation (optional) — a Workload Identity Pool + SAML provider consume the same kind of
# Entra ID enterprise app metadata; the provider's attribute mapping extracts the Entra ID group
# claim into attribute.entra_group, which is then bound (per role) to a project IAM role via a
# principalSet matching that Entra ID group's object ID.
# ---------------------------------------------------------------------------------------------

resource "google_iam_workload_identity_pool" "this" {
  count = var.enable_gcp_federation ? 1 : 0

  project                   = var.gcp_project_id
  workload_identity_pool_id = var.gcp_workload_identity_pool_id
  display_name              = var.gcp_workload_identity_pool_display_name
  description               = "Entra ID cross-cloud identity federation (managed by entra-id-cross-cloud-identity-module)"

  lifecycle {
    precondition {
      condition     = var.gcp_project_id != null
      error_message = "gcp_project_id must be set when enable_gcp_federation = true."
    }
    precondition {
      condition     = var.gcp_saml_idp_metadata_xml != null
      error_message = "gcp_saml_idp_metadata_xml must be set when enable_gcp_federation = true. Export it from the Entra ID portal, same as aws_saml_metadata_document."
    }
  }
}

resource "google_iam_workload_identity_pool_provider" "this" {
  count = var.enable_gcp_federation ? 1 : 0

  project                            = var.gcp_project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.this[0].workload_identity_pool_id
  workload_identity_pool_provider_id = "entra-id-saml"
  display_name                       = "Entra ID SAML"
  description                        = "SAML 2.0 provider fed by the Entra ID enterprise application's federation metadata"

  attribute_mapping = {
    "google.subject"        = "assertion.subject"
    "attribute.entra_group" = "assertion.attributes['http://schemas.microsoft.com/ws/2008/06/identity/claims/groups'][0]"
  }

  saml {
    idp_metadata_xml = var.gcp_saml_idp_metadata_xml
  }
}

resource "google_project_iam_member" "this" {
  for_each = var.enable_gcp_federation ? var.gcp_role_bindings : {}

  project = var.gcp_project_id
  role    = each.value.project_role
  member  = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.this[0].name}/attribute.entra_group/${azuread_group.this[each.key].object_id}"
}
