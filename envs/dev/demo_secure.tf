# Tài nguyên miễn phí, chuẩn bảo mật để demo Checkov xanh -> auto-apply -> Prowler.
resource "aws_ssm_parameter" "demo_secure" {
  name        = "/${var.project_name}/demo-secure"
  description = "Tham so demo luong secure Project III"
  type        = "String"
  value       = "secure-ok"
}