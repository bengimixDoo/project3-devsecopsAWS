# DEMO AN TOÀN — Module iam (copy sang modules/iam/demo_secure.tf để thay insecure_demo.tf).
# Áp dụng Least Privilege: trust đúng service cần thiết, quyền chỉ đọc trên đúng 1 bucket app.

# Sửa CKV_AWS_60 (HIGH): chỉ cho phép dịch vụ EC2 assume role, không dùng principal "*".
data "aws_iam_policy_document" "demo_secure_assume" {
  statement {
    sid     = "AllowEC2AssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "demo_secure" {
  name               = "${var.project_name}-demo-secure-role"
  assume_role_policy = data.aws_iam_policy_document.demo_secure_assume.json

  tags = {
    Name = "${var.project_name}-demo-secure-role"
    Tier = "secure-demo"
  }
}

# Sửa CKV_AWS_1, CKV_AWS_61, CKV_AWS_62, CKV_AWS_63, CKV_AWS_109, CKV_AWS_110, CKV_AWS_289, CKV2_AWS_40:
# - Bỏ actions "*" / "iam:*" / "sts:AssumeRole" và resource "*".
# - Tách đúng action s3:ListBucket (trên ARN bucket) và s3:GetObject (trên ARN object).
data "aws_iam_policy_document" "demo_secure_readonly_s3" {
  statement {
    sid    = "ListAppBucket"
    effect = "Allow"
    actions = [
      "s3:ListBucket",
    ]
    resources = [
      "arn:aws:s3:::${var.project_name}-app-${data.aws_caller_identity.current.account_id}",
    ]
  }

  statement {
    sid    = "ReadAppObjects"
    effect = "Allow"
    actions = [
      "s3:GetObject",
    ]
    resources = [
      "arn:aws:s3:::${var.project_name}-app-${data.aws_caller_identity.current.account_id}/*",
    ]
  }
}

resource "aws_iam_policy" "demo_secure" {
  name        = "${var.project_name}-demo-secure-s3-readonly"
  description = "Quyen toi thieu: chi doc du lieu trong bucket app"
  policy      = data.aws_iam_policy_document.demo_secure_readonly_s3.json
}

resource "aws_iam_role_policy_attachment" "demo_secure" {
  role       = aws_iam_role.demo_secure.name
  policy_arn = aws_iam_policy.demo_secure.arn
}
