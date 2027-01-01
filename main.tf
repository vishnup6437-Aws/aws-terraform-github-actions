# Automatically fetch Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  count       = var.ami_id == null ? 1 : 0
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# Select custom or automatically retrieved AMI
locals {
  selected_ami_id = var.ami_id != null ? var.ami_id : data.aws_ami.amazon_linux[0].id
}

# Networking module
module "networking" {
  source = "./modules/networking"

  vpc_cidr            = var.vpc_cidr
  public_subnet_cidrs = var.public_subnet_cidrs
  environment         = var.environment
}

# Compute module
module "compute" {
  source = "./modules/compute"

  vpc_id               = module.networking.vpc_id
  subnet_id            = module.networking.public_subnet_ids[0]
  ami_id               = local.selected_ami_id
  instance_type        = var.instance_type
  environment          = var.environment
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
}
