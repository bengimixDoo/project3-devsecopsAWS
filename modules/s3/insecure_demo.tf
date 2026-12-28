# DEMO KHÔNG AN TOÀN — Module s3 (copy sang modules/s3/insecure_demo.tf trên nhánh demo).
# KHÔNG merge vào main và KHÔNG apply lên AWS.
#
# Lưu ý: giữ đuôi .tf.example trong demo/ để Checkov trên main không quét nhầm.
# Dùng aws_s3_bucket_policy thay vì acl = "public-read" trực tiếp trên aws_s3_bucket
# (thuộc tính acl inline đã bị deprecated/gỡ bỏ ở AWS provider ~> 5.60).

resource "aws_s3_bucket" "insecure_demo" {
  bucket = "${var.project_name}-insecure-demo-${local.account_id}"

  # Cố tình KHÔNG khai báo:
  # - aws_s3_bucket_server_side_encryption_configuration -> CKV2_P3_1 (HIGH, check tự viết của project)
  # - aws_s3_bucket_public_access_block                  -> CKV2_AWS_6 (HIGH)
  # - aws_s3_bucket_versioning                           -> CKV_AWS_21 (MEDIUM, chỉ cảnh báo)
  # - aws_s3_bucket_lifecycle_configuration              -> CKV2_AWS_61 (LOW, chỉ cảnh báo)
  # - aws_s3_bucket_logging                              -> CKV_AWS_18 (LOW, chỉ cảnh báo)

  tags = {
    Name = "${var.project_name}-insecure-demo"
    Tier = "insecure-demo"
  }
}

# CKV_AWS_70 (HIGH): bucket policy cho phép bất kỳ ai (Principal "*") đọc mọi object.
data "aws_iam_policy_document" "insecure_demo_public" {
  statement {
    sid       = "AllowPublicRead"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.insecure_demo.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }
  }
}

resource "aws_s3_bucket_policy" "insecure_demo" {
  bucket = aws_s3_bucket.insecure_demo.id
  policy = data.aws_iam_policy_document.insecure_demo_public.json
}

# Gợi ý thêm nếu muốn demo cả CKV_AWS_53/54/55/56 (HIGH) thay cho CKV2_AWS_6:
# resource "aws_s3_bucket_public_access_block" "insecure_demo" {
#   bucket                  = aws_s3_bucket.insecure_demo.id
#   block_public_acls       = false # CKV_AWS_53 (HIGH)
#   block_public_policy     = false # CKV_AWS_54 (HIGH)
#   ignore_public_acls      = false # CKV_AWS_55 (HIGH)
#   restrict_public_buckets = false # CKV_AWS_56 (HIGH)
# }
