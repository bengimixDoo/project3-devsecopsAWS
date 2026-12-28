# DEMO KHÔNG AN TOÀN — Module network (copy sang modules/network/insecure_demo.tf trên nhánh demo).
# KHÔNG merge vào main và KHÔNG apply lên AWS.
#
# Lưu ý: giữ đuôi .tf.example trong demo/ vì ci-terraform.yml chạy Checkov trên toàn repo (directory: .).
# Nếu để đuôi .tf trên main, Checkov sẽ quét và chặn luôn cả main (kể cả khi đặt count = 0).

resource "aws_security_group" "insecure_demo" {
  name   = "${var.project_name}-insecure-demo-sg"
  vpc_id = aws_vpc.this.id
  # Cố tình bỏ trống description ở SG và các rule -> CKV_AWS_23 (MEDIUM, chỉ cảnh báo)

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # CKV_AWS_24 (CRITICAL): mở SSH cho toàn Internet
  }

  ingress {
    from_port   = 3389
    to_port     = 3389
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # CKV_AWS_25 (CRITICAL): mở RDP cho toàn Internet
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # CKV_AWS_260 (HIGH): mở HTTP không mã hóa cho toàn Internet
  }

  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] # CKV_AWS_277 (CRITICAL): mở toàn bộ cổng/giao thức vào VPC
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] # CKV_AWS_382 (MEDIUM, chỉ cảnh báo): cho phép outbound mọi cổng ra Internet
  }

  tags = {
    Name = "${var.project_name}-insecure-demo-sg"
    Tier = "insecure-demo"
  }
}
