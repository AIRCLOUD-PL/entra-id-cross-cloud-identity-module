output "group_ids" {
  description = "Map of role name to the Entra ID (Azure AD) group object ID created for that role."
  value       = { for role_name, group in azuread_group.this : role_name => group.object_id }
}

output "aws_iam_role_arns" {
  description = "Map of role name to the AWS IAM role ARN created for that role. Empty when enable_aws_federation = false."
  value       = { for role_name, role in aws_iam_role.this : role_name => role.arn }
}

output "gcp_workload_identity_pool_name" {
  description = "Full resource name of the GCP Workload Identity Pool (e.g. projects/<number>/locations/global/workloadIdentityPools/<pool-id>). Null when enable_gcp_federation = false."
  value       = var.enable_gcp_federation ? google_iam_workload_identity_pool.this[0].name : null
}
