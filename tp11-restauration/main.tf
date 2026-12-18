# -----------------------------------------------------------------------------
# TP11 - Timed restore test
# - One EC2 instance managed through Systems Manager (no SSH, no inbound rule)
# - The data volume, the snapshot and the S3 bucket are created by hand with the
#   AWS CLI during the lab: the point is to practise the restore procedure
# - Standalone: uses the default VPC, does not depend on any other TP
# -----------------------------------------------------------------------------

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "student" {
  description = "Ton prénom (minuscules, sans accent ni espace, 12 caractères max)"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,12}$", var.student))
    error_message = "student : minuscules, chiffres et tirets uniquement, 12 caractères max."
  }
}

locals {
  name = "codashop-${var.student}"
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

# No ingress block: the server is administered through Systems Manager only.
resource "aws_security_group" "restore" {
  name        = "${local.name}-restore"
  description = "No inbound rule - administration through Systems Manager only"
  vpc_id      = data.aws_vpc.default.id

  egress {
    description = "HTTPS to AWS services (SSM agent) and package repositories"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.name}-restore" }
}

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_instance" "app" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = data.aws_subnets.default.ids[0]
  vpc_security_group_ids = [aws_security_group.restore.id]

  # IAM profile provided by the Learner Lab (roles cannot be created)
  iam_instance_profile = "LabInstanceProfile"

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  metadata_options {
    http_tokens = "required" # IMDSv2 required (security best practice)
  }

  tags = { Name = "${local.name}-restore" }
}

output "instance_id" {
  description = "Identifiant du serveur"
  value       = aws_instance.app.id
}

output "az" {
  description = "Zone de disponibilité du serveur : un volume EBS doit être créé dans la même"
  value       = aws_instance.app.availability_zone
}
