terraform {
  backend "s3" {
    bucket       = "vishnu6437-terraform-state-guvi"
    key          = "project03/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
