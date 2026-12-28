# DEMO AN TOÀN — Module s3.
# Đồng bộ chuẩn bảo mật với modules/s3/reports.tf: versioning, SSE-S3, chặn public, lifecycle, ép HTTPS.

resource "aws_s3_bucket" "demo_secure" {
  #checkov:skip=CKV_AWS_18:Khong tao them bucket access log rieng cho du lieu demo
  bucket = "${var.project_name}-demo-secure-${local.account_id}"

  tags = {
    Name = "${var.project_name}-demo-secure"
    Tier = "secure-demo"
  }
}

# Sửa CKV_AWS_21 (MEDIUM): bật versioning để chống xóa/ghi đè nhầm dữ liệu.
resource "aws_s3_bucket_versioning" "demo_secure" {
  bucket = aws_s3_bucket.demo_secure.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Sửa CKV2_P3_1 (HIGH, custom policy) & CKV_AWS_19 (HIGH): khai báo mã hóa SSE-S3 tường minh.
# (CKV_AWS_145 đòi KMS CMK đã được waive trong .checkov.yaml vì chi phí demo.)
resource "aws_s3_bucket_server_side_encryption_configuration" "demo_secure" {
  bucket = aws_s3_bucket.demo_secure.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Sửa CKV2_AWS_6 (HIGH) & CKV_AWS_53/54/55/56 (HIGH): khóa toàn bộ truy cập public.
resource "aws_s3_bucket_public_access_block" "demo_secure" {
  bucket                  = aws_s3_bucket.demo_secure.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Sửa CKV2_AWS_61 (LOW): tự động dọn object cũ và multipart upload dở dang.
resource "aws_s3_bucket_lifecycle_configuration" "demo_secure" {
  bucket = aws_s3_bucket.demo_secure.id

  rule {
    id     = "expire-demo-objects"
    status = "Enabled"

    filter {}

    expiration {
      days = 30
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

# Sửa CKV_AWS_70 (HIGH): bỏ Allow Principal "*", chuyển sang Deny mọi request không dùng HTTPS.
data "aws_iam_policy_document" "demo_secure_tls_only" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.demo_secure.arn,
      "${aws_s3_bucket.demo_secure.arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "demo_secure" {
  bucket = aws_s3_bucket.demo_secure.id
  policy = data.aws_iam_policy_document.demo_secure_tls_only.json

  # Phải tạo Public Access Block trước khi gắn bucket policy.
  depends_on = [aws_s3_bucket_public_access_block.demo_secure]
}

# Ghi chú: CKV_AWS_18 (S3 access logging) được waiver inline vì demo không tạo thêm bucket log riêng.
# Các check CKV_AWS_144 (cross-region replication), CKV_AWS_145 (KMS CMK), CKV2_AWS_62 (event notification)
# đã được waive có lý do trong .checkov.yaml.
