# Môi trường dev — đang ở trạng thái dọn hạ tầng (giữ OIDC + 2 IAM role để không phải cấu hình lại).
# Muốn dựng lại VPC và S3 sau này, chỉ cần gọi lại module "network" và module "s3" rồi bật cspm_reports_write = true.

module "iam" {
  source = "../../modules/iam"

  project_name              = var.project_name
  create_cspm_readonly_role = var.create_cspm_readonly_role
  cspm_sub_claims           = var.cspm_sub_claims
  cspm_reports_write        = false
  reports_bucket_arn        = ""

  create_github_oidc = var.create_github_oidc
  github_owner       = var.github_owner
  github_repo        = var.github_repo
  github_sub_claims  = var.github_sub_claims
}
