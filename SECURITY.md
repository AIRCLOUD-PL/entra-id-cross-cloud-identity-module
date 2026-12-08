# Security Policy

## Supported Versions

We actively support the following versions with security updates:

| Version | Supported          |
| ------- | ------------------ |
| 1.x.x   | :white_check_mark: |
| < 1.0   | :x:                |

## Reporting a Vulnerability

If you discover a security vulnerability in this Terraform module, please report it to our security team.

### How to Report

1. **Do not create a public GitHub issue** for security vulnerabilities
2. Email security@aircloud.pl with details
3. Include:
   - Description of the vulnerability
   - Steps to reproduce
   - Potential impact
   - Suggested fix (if any)

### Response Timeline

- **Initial Response**: Within 24 hours
- **Vulnerability Assessment**: Within 72 hours
- **Fix Development**: Within 1-2 weeks for critical issues
- **Public Disclosure**: After fix is deployed

## Security Best Practices

This module manages identity and cross-cloud trust relationships, so a misconfiguration has a direct blast radius on who can assume access in AWS/GCP. It implements several security best practices:

- **Least privilege by design**: Entra ID groups map 1:1 to logical roles; AWS IAM roles and GCP project bindings are only created for roles you explicitly list in `aws_role_role_mappings` / `gcp_role_bindings`.
- **Federation is opt-in**: `enable_aws_federation` and `enable_gcp_federation` default to `false`. Azure-only usage never touches AWS/GCP credentials or state.
- **No secrets in this module**: SAML federation metadata (`aws_saml_metadata_document`, `gcp_saml_idp_metadata_xml`) is federation *metadata* (public signing certificate + endpoint URLs), not a credential — but still treat it as configuration-sensitive and avoid committing it to a public repository. It must be exported from the Entra ID portal and supplied by the caller (see README Prerequisites); this module does not fetch or store it.
- **Trust policy review**: Review the generated `aws_iam_role` trust policies (`AssumeRoleWithSAML` + `SAML:aud` condition) and GCP workload identity attribute mappings/conditions before applying in production — they define who can assume what.

## Security Scanning

We use automated tools to scan for vulnerabilities:

- **Checkov**: Infrastructure as Code security scanning
- **TFLint**: Terraform linting and best practices
- **Trivy**: Container and IaC vulnerability scanning

## Contact

For security-related questions: security@aircloud.pl
