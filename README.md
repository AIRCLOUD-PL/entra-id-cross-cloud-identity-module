<p align="center">
  <a href="https://aircloud.com.pl"><img src=".github/assets/banner.png" alt="AIRCLOUD: DevOps, cloud and AI engineering" width="100%"></a>
</p>

# entra-id-cross-cloud-identity-module

**Entra ID (Azure AD) as the central identity source for cross-cloud RBAC — azuread 3.x, optional AWS/GCP federation, CI-validated.**

[![CI](https://github.com/AIRCLOUD-PL/entra-id-cross-cloud-identity-module/actions/workflows/ci.yml/badge.svg)](https://github.com/AIRCLOUD-PL/entra-id-cross-cloud-identity-module/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/AIRCLOUD-PL/entra-id-cross-cloud-identity-module?sort=semver)](https://github.com/AIRCLOUD-PL/entra-id-cross-cloud-identity-module/releases)

This Terraform module manages Entra ID groups as logical roles, and optionally federates those
roles into AWS (SAML 2.0 identity provider + IAM roles) and GCP (Workload Identity Federation,
SAML-based), so a human user's Entra ID group membership determines what they can assume in
AWS/GCP — without separate AWS/GCP user accounts.

## Features

- **Entra ID groups as roles**: one `azuread_group` per logical role, with members managed as a set of object IDs.
- **Optional AWS federation**: SAML identity provider + one IAM role per mapped role, trusting the provider via `AssumeRoleWithSAML`.
- **Optional GCP federation**: Workload Identity Pool + SAML provider, with project IAM bindings per mapped role.
- **Azure-only by default**: both federation paths are off (`enable_aws_federation = false`, `enable_gcp_federation = false`) unless explicitly enabled — no AWS/GCP credentials required for Azure-only usage.

## Prerequisites — read this before using federation

This module **does not** create the Entra ID enterprise application or its SAML SSO
configuration. That is a manual, outside-Terraform step with its own complexity (claims
mapping, certificate rollover, admin consent) and is intentionally **out of scope for v1.0.0**.
Before enabling federation:

1. In the Entra ID portal, create an **Enterprise application** for AWS SSO and/or GCP
   Workload Identity Federation, and configure SAML-based single sign-on for it.
2. Export the application's **Federation Metadata XML** (Enterprise application > Single
   sign-on > SAML Signing Certificate > Federation Metadata XML) and pass it to this module as
   `aws_saml_metadata_document` / `gcp_saml_idp_metadata_xml`.
3. Configure the enterprise application's SAML claims so the relevant group identifier is
   emitted as a claim — the GCP provider's attribute mapping in this module expects a group
   claim it can map to `attribute.entra_group`; AWS's `SAML:aud` condition expects the standard
   `https://signin.aws.amazon.com/saml` audience.

This module only **consumes** that metadata (via `aws_iam_saml_provider` / the GCP
`saml { idp_metadata_xml = ... }` provider block); it never fetches or generates it itself,
since the `azuread` provider does not expose enterprise application SSO metadata cleanly.

### Other out-of-scope / manual items

- **Entra ID enterprise application creation and SAML claims configuration** — portal/Graph API step, manual prerequisite (see above).
- **Service-to-service / workload federated identity** (e.g. GitHub Actions OIDC into Azure, or GCP workload identity for service accounts) — a different use case than human-user RBAC; not handled by this module.
- **AWS account / GCP project provisioning** — this module assumes the target AWS account and GCP project already exist.
- **Fine-grained AWS permission policies** — v1.0.0 only supports attaching existing `managed_policy_arns` and an optional `permissions_boundary_arn`; writing custom inline policies is left to the caller.

## Usage

Pin the module to a release tag:

```hcl
module "identity" {
  source = "git::https://github.com/AIRCLOUD-PL/entra-id-cross-cloud-identity-module.git?ref=v1.0.0"

  roles = {
    "platform-admins" = {
      display_name = "platform-admins"
      description  = "Full platform administration access across clouds"
    }
  }
}
```

All inputs and outputs are listed in the generated reference below ([Inputs](#inputs),
[Outputs](#outputs)). Worked examples live in [`examples/`](examples/):

- [`examples/basic-groups`](examples/basic-groups/) — Entra ID groups only, no federation.
- [`examples/full-federation`](examples/full-federation/) — groups + AWS SAML federation + GCP Workload Identity Federation.

```hcl
module "identity" {
  source = "git::https://github.com/AIRCLOUD-PL/entra-id-cross-cloud-identity-module.git?ref=v1.0.0"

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
  }

  enable_aws_federation      = true
  aws_saml_metadata_document = file("${path.module}/entra-aws-federation-metadata.xml")

  aws_role_role_mappings = {
    "platform-admins" = {
      iam_role_name       = "entra-platform-admins"
      managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    }
  }
}
```

## Security Features

- **Federation is opt-in**: `enable_aws_federation` / `enable_gcp_federation` default to `false`; Azure-only usage never evaluates AWS/GCP resources.
- **Scoped by design**: AWS IAM roles and GCP project bindings are only created for the roles you explicitly list in `aws_role_role_mappings` / `gcp_role_bindings` — no wildcard grants.
- **Standard SAML trust conditions**: AWS IAM role trust policies use the documented `AssumeRoleWithSAML` + `SAML:aud` pattern; review them (and the GCP attribute mapping/condition) before applying to production.

## Examples

See the [examples](./examples/) directory for complete usage examples:

- [Basic Groups](./examples/basic-groups/) — Entra ID groups only.
- [Full Federation](./examples/full-federation/) — groups + AWS + GCP federation, with placeholder SAML metadata.

## Contributing

Please read our [contributing guidelines](CONTRIBUTING.md) before submitting pull requests.

## License

This module is licensed under the MIT License. See [LICENSE](LICENSE) for details.

## Reference

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 5.0 |
| <a name="requirement_azuread"></a> [azuread](#requirement\_azuread) | ~> 3.0 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 5.100.0 |
| <a name="provider_azuread"></a> [azuread](#provider\_azuread) | 3.10.0 |
| <a name="provider_google"></a> [google](#provider\_google) | 6.50.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_saml_provider.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_saml_provider) | resource |
| [azuread_group.this](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/group) | resource |
| [google_iam_workload_identity_pool.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/iam_workload_identity_pool) | resource |
| [google_iam_workload_identity_pool_provider.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/iam_workload_identity_pool_provider) | resource |
| [google_project_iam_member.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region used to configure the aws provider. Required by Terraform even when enable\_aws\_federation = false, because the provider block is always evaluated. | `string` | `"eu-west-1"` | no |
| <a name="input_aws_role_role_mappings"></a> [aws\_role\_role\_mappings](#input\_aws\_role\_role\_mappings) | AWS IAM roles to create per Entra ID role, keyed by the same role names used in var.roles.<br/>Only used when enable\_aws\_federation = true. Each IAM role trusts the SAML identity provider<br/>created from aws\_saml\_metadata\_document, so Entra ID group membership determines who can<br/>assume it via AssumeRoleWithSAML. | <pre>map(object({<br/>    iam_role_name            = string<br/>    permissions_boundary_arn = optional(string)<br/>    managed_policy_arns      = optional(list(string), [])<br/>  }))</pre> | `{}` | no |
| <a name="input_aws_saml_metadata_document"></a> [aws\_saml\_metadata\_document](#input\_aws\_saml\_metadata\_document) | SAML federation metadata XML for the Entra ID enterprise application configured for AWS SSO.<br/>This is exported manually from the Entra ID portal (Enterprise application > Single sign-on ><br/>SAML Signing Certificate > Federation Metadata XML) — this module does not fetch or generate it.<br/>Required when enable\_aws\_federation = true. | `string` | `null` | no |
| <a name="input_enable_aws_federation"></a> [enable\_aws\_federation](#input\_enable\_aws\_federation) | Whether to federate Entra ID roles into AWS via a SAML 2.0 identity provider and IAM roles. When false, no AWS resources are created and no AWS credentials are required. | `bool` | `false` | no |
| <a name="input_enable_gcp_federation"></a> [enable\_gcp\_federation](#input\_enable\_gcp\_federation) | Whether to federate Entra ID roles into GCP via Workload Identity Federation (SAML). When false, no GCP resources are created and no GCP credentials are required. | `bool` | `false` | no |
| <a name="input_gcp_project_id"></a> [gcp\_project\_id](#input\_gcp\_project\_id) | GCP project ID that hosts the Workload Identity Pool and receives the project-level IAM bindings. Required when enable\_gcp\_federation = true. | `string` | `null` | no |
| <a name="input_gcp_role_bindings"></a> [gcp\_role\_bindings](#input\_gcp\_role\_bindings) | GCP project-level IAM role to bind per Entra ID role, keyed by the same role names used in<br/>var.roles. Only used when enable\_gcp\_federation = true. The federated principal for each role<br/>is derived from the Workload Identity Pool's attribute.entra\_group mapping, matched against the<br/>corresponding Entra ID group's object ID — see README for the required SAML claim mapping. | <pre>map(object({<br/>    project_role = string<br/>  }))</pre> | `{}` | no |
| <a name="input_gcp_saml_idp_metadata_xml"></a> [gcp\_saml\_idp\_metadata\_xml](#input\_gcp\_saml\_idp\_metadata\_xml) | SAML federation metadata XML for the Entra ID enterprise application configured for GCP<br/>Workload Identity Federation SSO. Exported manually from the Entra ID portal, same as<br/>aws\_saml\_metadata\_document (the two enterprise app registrations are typically separate).<br/>Required when enable\_gcp\_federation = true. | `string` | `null` | no |
| <a name="input_gcp_workload_identity_pool_display_name"></a> [gcp\_workload\_identity\_pool\_display\_name](#input\_gcp\_workload\_identity\_pool\_display\_name) | Display name of the GCP Workload Identity Pool used for Entra ID SAML federation. Only used when enable\_gcp\_federation = true. | `string` | `"Entra ID cross-cloud identity"` | no |
| <a name="input_gcp_workload_identity_pool_id"></a> [gcp\_workload\_identity\_pool\_id](#input\_gcp\_workload\_identity\_pool\_id) | ID of the GCP Workload Identity Pool used for Entra ID SAML federation. Only used when enable\_gcp\_federation = true. | `string` | `"entra-id-cross-cloud-pool"` | no |
| <a name="input_roles"></a> [roles](#input\_roles) | Logical roles to create as Entra ID (Azure AD) groups, keyed by role name (e.g. "platform-admins", "billing-readonly"). Group membership in Entra ID is the single source of truth for who can assume the corresponding AWS/GCP access when federation is enabled. | <pre>map(object({<br/>    display_name      = string<br/>    description       = optional(string)<br/>    member_object_ids = optional(list(string), [])<br/>  }))</pre> | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_aws_iam_role_arns"></a> [aws\_iam\_role\_arns](#output\_aws\_iam\_role\_arns) | Map of role name to the AWS IAM role ARN created for that role. Empty when enable\_aws\_federation = false. |
| <a name="output_gcp_workload_identity_pool_name"></a> [gcp\_workload\_identity\_pool\_name](#output\_gcp\_workload\_identity\_pool\_name) | Full resource name of the GCP Workload Identity Pool (e.g. projects/<number>/locations/global/workloadIdentityPools/<pool-id>). Null when enable\_gcp\_federation = false. |
| <a name="output_group_ids"></a> [group\_ids](#output\_group\_ids) | Map of role name to the Entra ID (Azure AD) group object ID created for that role. |
<!-- END_TF_DOCS -->

---

## Part of the AIRCLOUD Azure module catalog

Browse all modules with usage snippets in the [module catalog](https://aircloud-pl.github.io/) or on [github.com/AIRCLOUD-PL](https://github.com/AIRCLOUD-PL). Built and maintained by [AIRCLOUD](https://aircloud.com.pl): DevOps, cloud and AI engineering. Need a hand with Azure landing zones or platform engineering? See [aircloud.com.pl/consulting](https://aircloud.com.pl/consulting).
