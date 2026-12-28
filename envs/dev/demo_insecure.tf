# File mẫu cố ý sai cấu hình để demo Checkov gate (KHÔNG merge vào main).
resource "aws_security_group" "demo_open_ssh" {
  name        = "project3-demo-open-ssh"
  description = "Demo SSH 22 mo ra Internet (CKV_AWS_24)"
  vpc_id      = module.network.vpc_id

  ingress {
    description = "SSH mo 0.0.0.0/0"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_s3_bucket" "demo_unencrypted" {
  bucket = "${var.project_name}-demo-insecure-697020387061"
}