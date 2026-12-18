# -----------------------------------------------------------------------------
# TP10 - Administration without SSH
# - Two EC2 instances with NO key pair and NO inbound rule at all
# - They are managed through AWS Systems Manager (Session Manager, Run Command)
#   thanks to the SSM agent (preinstalled on Amazon Linux 2023) and the
#   LabInstanceProfile role, which carries AmazonSSMManagedInstanceCore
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

variable "instance_count" {
  description = "Nombre de serveurs de la flotte"
  type        = number
  default     = 2
}

locals {
  name = "codashop-${var.student}"
}

# --- Network: default VPC ------------------------------------------------------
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

  filter {
    name   = "availability-zone"
    values = ["us-east-1a", "us-east-1b", "us-east-1c", "us-east-1d", "us-east-1f"]
  }
}

# No ingress block: nothing can connect TO these servers, not even on port 22.
# The SSM agent only needs OUTBOUND HTTPS to reach the Systems Manager service.
resource "aws_security_group" "fleet" {
  name        = "${local.name}-fleet"
  description = "No inbound rule - administration through Session Manager only"
  vpc_id      = data.aws_vpc.default.id

  egress {
    description = "HTTPS to AWS services (SSM agent) and package repositories"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.name}-fleet" }
}

# --- Compute ---------------------------------------------------------------------
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_instance" "fleet" {
  count = var.instance_count

  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = data.aws_subnets.default.ids[count.index % length(data.aws_subnets.default.ids)]
  vpc_security_group_ids = [aws_security_group.fleet.id]

  # No key_name: there is no SSH key on these servers.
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

  tags = {
    Name  = "${local.name}-fleet-${count.index + 1}"
    Fleet = local.name # Run Command targets the whole fleet with this tag
  }
}

# --- Outputs ---------------------------------------------------------------------
output "instance_ids" {
  description = "Identifiants des serveurs de la flotte"
  value       = aws_instance.fleet[*].id
}

output "fleet_tag" {
  description = "Valeur du tag Fleet, à utiliser comme cible de Run Command"
  value       = local.name
}

output "count_inbound_rules" {
  description = "Commande qui compte les règles entrantes du security group (attendu : 0)"
  value       = "aws ec2 describe-security-group-rules --filters Name=group-id,Values=${aws_security_group.fleet.id} --query 'length(SecurityGroupRules[?!IsEgress])'"
}
