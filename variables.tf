variable "roles" {
  description = "Logical roles to create as Entra ID (Azure AD) groups, keyed by role name (e.g. \"platform-admins\", \"billing-readonly\"). Group membership in Entra ID is the single source of truth for who can assume the corresponding AWS/GCP access when federation is enabled."
  type = map(object({
    display_name      = string
    description       = optional(string)
    member_object_ids = optional(list(string), [])
  }))
}

variable "aws_region" {
  description = "AWS region used to configure the aws provider. Required by Terraform even when enable_aws_federation = false, because the provider block is always evaluated."
  type        = string
  default     = "eu-west-1"
}

variable "enable_aws_federation" {
  description = "Whether to federate Entra ID roles into AWS via a SAML 2.0 identity provider and IAM roles. When false, no AWS resources are created and no AWS credentials are required."
  type        = bool
  default     = false
}

variable "aws_saml_metadata_document" {
  description = <<-EOT
    SAML federation metadata XML for the Entra ID enterprise application configured for AWS SSO.
    This is exported manually from the Entra ID portal (Enterprise application > Single sign-on >
    SAML Signing Certificate > Federation Metadata XML) — this module does not fetch or generate it.
    Required when enable_aws_federation = true.
  EOT
  type        = string
  default     = null
  sensitive   = false
}

variable "aws_role_role_mappings" {
  description = <<-EOT
    AWS IAM roles to create per Entra ID role, keyed by the same role names used in var.roles.
    Only used when enable_aws_federation = true. Each IAM role trusts the SAML identity provider
    created from aws_saml_metadata_document, so Entra ID group membership determines who can
    assume it via AssumeRoleWithSAML.
  EOT
  type = map(object({
    iam_role_name            = string
    permissions_boundary_arn = optional(string)
    managed_policy_arns      = optional(list(string), [])
  }))
  default = {}
}

variable "enable_gcp_federation" {
  description = "Whether to federate Entra ID roles into GCP via Workload Identity Federation (SAML). When false, no GCP resources are created and no GCP credentials are required."
  type        = bool
  default     = false
}

variable "gcp_project_id" {
  description = "GCP project ID that hosts the Workload Identity Pool and receives the project-level IAM bindings. Required when enable_gcp_federation = true."
  type        = string
  default     = null
}

variable "gcp_workload_identity_pool_id" {
  description = "ID of the GCP Workload Identity Pool used for Entra ID SAML federation. Only used when enable_gcp_federation = true."
  type        = string
  default     = "entra-id-cross-cloud-pool"
}

variable "gcp_workload_identity_pool_display_name" {
  description = "Display name of the GCP Workload Identity Pool used for Entra ID SAML federation. Only used when enable_gcp_federation = true."
  type        = string
  default     = "Entra ID cross-cloud identity"
}

variable "gcp_saml_idp_metadata_xml" {
  description = <<-EOT
    SAML federation metadata XML for the Entra ID enterprise application configured for GCP
    Workload Identity Federation SSO. Exported manually from the Entra ID portal, same as
    aws_saml_metadata_document (the two enterprise app registrations are typically separate).
    Required when enable_gcp_federation = true.
  EOT
  type        = string
  default     = null
}

variable "gcp_role_bindings" {
  description = <<-EOT
    GCP project-level IAM role to bind per Entra ID role, keyed by the same role names used in
    var.roles. Only used when enable_gcp_federation = true. The federated principal for each role
    is derived from the Workload Identity Pool's attribute.entra_group mapping, matched against the
    corresponding Entra ID group's object ID — see README for the required SAML claim mapping.
  EOT
  type = map(object({
    project_role = string
  }))
  default = {}
}
