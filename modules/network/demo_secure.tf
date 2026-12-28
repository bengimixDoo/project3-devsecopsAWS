# DEMO AN TOÀN — Module network.
# Đạt toàn bộ check CRITICAL/HIGH của Checkov và bổ sung mô tả rõ ràng cho từng rule.

resource "aws_security_group" "demo_secure" {
  #checkov:skip=CKV2_AWS_5:Demo SG khong gan EC2/ENI de tranh phat sinh chi phi AWS
  name        = "${var.project_name}-demo-secure-sg"
  description = "Security group mau: chi cho phep HTTPS noi bo trong VPC"
  vpc_id      = aws_vpc.this.id

  # Sửa CKV_AWS_24, CKV_AWS_25, CKV_AWS_260, CKV_AWS_277, CKV_AWS_23:
  # - Bỏ SSH (22), RDP (3389), HTTP (80), all-traffic (-1) và 0.0.0.0/0.
  # - Chỉ nhận HTTPS (443) từ dải CIDR nội bộ của VPC.
  ingress {
    description = "Chi cho phep HTTPS tu trong VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Sửa CKV_AWS_382 và CKV_AWS_23:
  # - Giới hạn egress theo cổng và dải CIDR cần thiết thay vì protocol "-1" ra 0.0.0.0/0.
  egress {
    description = "Chi cho phep HTTPS outbound trong VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = {
    Name = "${var.project_name}-demo-secure-sg"
    Tier = "secure-demo"
  }
}

# Ghi chú: CKV2_AWS_5 được waiver inline có lý do vì bản demo không tạo EC2/ENI để tránh phát sinh chi phí AWS.
