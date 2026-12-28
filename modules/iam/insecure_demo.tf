# DEMO KHÔNG AN TOÀN — Module iam (copy sang modules/iam/insecure_demo.tf trên nhánh demo).
# KHÔNG merge vào main và KHÔNG apply lên AWS.
#
# Lưu ý: giữ đuôi .tf.example trong demo/ để Checkov trên main không quét nhầm.

# CKV_AWS_60 (HIGH): trust policy cho phép bất kỳ AWS principal nào ("*") assume role.
data "aws_iam_policy_document" "insecure_demo_assume" {
  statement {
    sid     = "AllowAnyoneAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }
  }
}

resource "aws_iam_role" "insecure_demo" {
  name               = "${var.project_name}-insecure-demo-role"
  assume_role_policy = data.aws_iam_policy_document.insecure_demo_assume.json

  tags = {
    Name = "${var.project_name}-insecure-demo-role"
    Tier = "insecure-demo"
  }
}

# Gom các lỗi IAM nghiêm trọng thường gặp khi cấp quyền quá rộng (vi phạm Least Privilege).
data "aws_iam_policy_document" "insecure_demo_policy" {
  # CKV_AWS_1 (CRITICAL), CKV_AWS_62 (CRITICAL), CKV_AWS_63 (HIGH): full admin "*/*"
  statement {
    sid       = "FullAdminWildcard"
    effect    = "Allow"
    actions   = ["*"]
    resources = ["*"]
  }

  # CKV2_AWS_40 (CRITICAL), CKV_AWS_109 (HIGH), CKV_AWS_110 (HIGH), CKV_AWS_289 (HIGH):
  # toàn quyền quản trị IAM, có thể tự leo thang đặc quyền (privilege escalation).
  statement {
    sid       = "FullIAMPrivileges"
    effect    = "Allow"
    actions   = ["iam:*"]
    resources = ["*"]
  }

  # CKV_AWS_61 (HIGH): cho phép assume bất kỳ role nào trong account.
  statement {
    sid       = "AssumeAnyRole"
    effect    = "Allow"
    actions   = ["sts:AssumeRole"]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "insecure_demo" {
  name   = "${var.project_name}-insecure-demo-policy"
  policy = data.aws_iam_policy_document.insecure_demo_policy.json
}

resource "aws_iam_role_policy_attachment" "insecure_demo" {
  role       = aws_iam_role.insecure_demo.name
  policy_arn = aws_iam_policy.insecure_demo.arn
}
