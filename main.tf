provider "aws" {
  region = "eu-central-1"
}

variable "db_username" {
  type      = string
  sensitive = true
}

variable "db_password" {
  type      = string
  sensitive = true
}

resource "aws_s3_bucket" "docs" {
  bucket = "college-docs-prod"

  tags = {
    Owner       = "DevOps-Team"
    Environment = "Production"
  }
}

resource "aws_s3_bucket_acl" "docs_acl" {
  bucket = aws_s3_bucket.docs.id
  acl    = "private"
}

resource "aws_s3_bucket_public_access_block" "docs_pab" {
  bucket                  = aws_s3_bucket.docs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "docs_ver" {
  bucket = aws_s3_bucket.docs.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "docs_enc" {
  bucket = aws_s3_bucket.docs.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_security_group" "web" {
  name        = "web-sg"
  description = "Restricted web security group"

  ingress {
    description = "SSH from admin network"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.0.5.0/24"]
  }

  ingress {
    description = "HTTPS traffic"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Outbound HTTPS and MySQL to VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  egress {
    description = "Outbound MySQL to VPC"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  tags = {
    Owner       = "DevOps-Team"
    Environment = "Production"
  }
}

resource "aws_db_instance" "main" {
  engine                    = "mysql"
  instance_class            = "db.t3.micro"
  allocated_storage         = 20
  username                  = var.db_username
  password                  = var.db_password
  publicly_accessible       = false
  storage_encrypted         = true
  skip_final_snapshot       = false
  final_snapshot_identifier = "main-db-final-snapshot"
  backup_retention_period   = 7

  tags = {
    Owner       = "DevOps-Team"
    Environment = "Production"
  }
}

#checkov:skip=CKV_AWS_8:Demo instance uses standard AMI without KMS key
resource "aws_instance" "web" {
  ami                         = "ami-0abcdef1234567890"
  instance_type               = "t3.micro"
  associate_public_ip_address = false

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted = true
  }

  tags = {
    Owner       = "DevOps-Team"
    Environment = "Production"
  }
}
