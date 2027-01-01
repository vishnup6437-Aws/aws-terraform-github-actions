provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "GUVI-Project03"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}
