# Contributing to entra-id-cross-cloud-identity-module

## 🤝 Welcome Contributors!

Thank you for your interest in contributing to this Entra ID cross-cloud identity Terraform module! This guide will help you get started.

## 📋 Prerequisites

- **Terraform**: >= 1.5.0
- **Git**: Latest version
- **Azure CLI**: Latest version, `az login` against a tenant where you can manage Entra ID groups (`Groups.ReadWrite.All` / Groups Administrator or similar) — required for any change, since `azuread` is the primary provider.
- **AWS CLI**: Only needed when testing changes with `enable_aws_federation = true` (the `aws_iam_saml_provider` / `aws_iam_role` resources).
- **gcloud CLI**: Only needed when testing changes with `enable_gcp_federation = true` (the `google_iam_workload_identity_pool` / `google_iam_workload_identity_pool_provider` resources).
- A valid Entra ID enterprise application with SAML SSO configured and its federation metadata XML exported, if you intend to exercise the federation paths against real infrastructure (see README Prerequisites — this module does not create that application).

## 🏗️ Development Environment Setup

### 1. Clone the Repository
```bash
git clone https://github.com/AIRCLOUD-PL/entra-id-cross-cloud-identity-module.git
cd entra-id-cross-cloud-identity-module
```

### 2. Set Up Credentials

```bash
# Entra ID (azuread provider) — always required
az login
az account set --subscription "your-subscription-id"

# AWS (only if testing enable_aws_federation = true)
aws configure
# or environment variables: AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY / AWS_REGION

# GCP (only if testing enable_gcp_federation = true)
gcloud auth application-default login
gcloud config set project your-project-id
```

### 3. Validate Locally

```bash
terraform fmt -recursive -check .
terraform init -backend=false
terraform validate

# Each example is self-contained and must validate independently
cd examples/basic-groups && terraform init -backend=false && terraform validate && cd -
cd examples/full-federation && terraform init -backend=false && terraform validate && cd -
```

## 📝 Contribution Workflow

### 1. Create Feature Branch
```bash
git checkout -b feature/your-feature-name
```

### 2. Make Changes
- Follow our coding standards
- Update documentation and the `examples/` when inputs/outputs change
- Regenerate the README reference tables: `terraform-docs markdown table --config .terraform-docs.yml .`

### 3. Run Checks Locally
```bash
terraform fmt -recursive .
terraform init -backend=false && terraform validate
gitleaks detect --no-git -v
```

### 4. Submit Pull Request
- Fill out the PR template completely
- Ensure all CI checks pass (fmt, validate, Trivy/Checkov — scanners are non-blocking but review their findings)
- Request review from the module maintainers

## 🎯 Types of Contributions

### 🐛 Bug Fixes
- Fix incorrect SAML trust policy / attribute mapping syntax
- Resolve Terraform validation issues
- Correct provider schema drift (azuread/aws/google major version bumps)

### ✨ New Features
- Extend role-to-federation mapping options
- Improve conditional logic for optional AWS/GCP federation
- Add new worked examples

### 📚 Documentation
- Update README files
- Improve code comments
- Clarify the manual, outside-Terraform prerequisites (Entra ID enterprise app / SAML metadata export)

## 📐 Coding Standards

### Terraform Code
```hcl
# Use descriptive resource names, gate optional-provider resources behind feature flags
resource "aws_iam_role" "federated" {
  for_each = var.enable_aws_federation ? var.aws_role_role_mappings : {}

  name                 = each.value.iam_role_name
  assume_role_policy   = data.aws_iam_policy_document.saml_trust[0].json
  managed_policy_arns  = each.value.managed_policy_arns
  permissions_boundary = each.value.permissions_boundary_arn
}
```

## 🔒 Security Guidelines

### Security Requirements
- ✅ Federation resources must always be gated behind `enable_aws_federation` / `enable_gcp_federation`
- ✅ Never hardcode or commit real SAML federation metadata, tenant IDs, or account/project IDs
- ✅ Keep AWS/GCP role bindings scoped to the roles explicitly listed by the caller (no wildcard grants)
- ✅ Review trust policy conditions (`SAML:aud`, attribute mappings) on every change

### Security Testing
- Run `gitleaks` before every commit
- `terraform validate` must pass for the root module and both examples
- Security audit before major (breaking) releases

## 📊 Module Structure

```
entra-id-cross-cloud-identity-module/
├── main.tf              # azuread_group + optional AWS/GCP federation resources
├── variables.tf         # Input variables
├── outputs.tf           # Output values
├── versions.tf          # Provider requirements + always-on provider blocks
├── README.md            # Module documentation
├── SECURITY.md          # Security considerations
├── examples/
│   ├── basic-groups/        # Entra ID groups only, no federation
│   └── full-federation/     # Groups + AWS SAML + GCP WIF federation
└── .github/workflows/    # CI/CD pipeline
```

## 📋 Pull Request Checklist

Before submitting your PR, ensure:

- [ ] **Code Quality**
  - [ ] `terraform fmt -check -recursive` passes
  - [ ] `terraform validate` passes in root and both examples
  - [ ] Code follows style guidelines

- [ ] **Documentation**
  - [ ] README reference tables regenerated with `terraform-docs`
  - [ ] Examples updated if inputs/outputs changed
  - [ ] Manual prerequisites section still accurate

- [ ] **Security**
  - [ ] `gitleaks` run with no findings
  - [ ] No secrets or real tenant/account/project identifiers in code or examples
  - [ ] Federation resources still correctly gated behind their feature flags

## 📞 Getting Help

- **GitHub Issues**: Bug reports and feature requests
- **GitHub Discussions**: General questions and ideas
- **Email**: azure-modules@aircloud.pl

## 📄 License

By contributing, you agree that your contributions will be licensed under the MIT License, same as this project.

---

**Happy Contributing!**
