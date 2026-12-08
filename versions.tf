terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

# The aws and google provider blocks are always evaluated by Terraform, even when every
# resource that uses them has count = 0 (enable_aws_federation / enable_gcp_federation = false).
# Keep them configured with sensible, variable-backed defaults so `terraform validate` and
# `terraform plan` succeed whether or not federation is enabled, and whether or not the
# corresponding CLI/credentials are available.
provider "aws" {
  region = var.aws_region
}

provider "google" {
  project = coalesce(var.gcp_project_id, "placeholder-project")
}
