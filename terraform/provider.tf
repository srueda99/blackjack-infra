provider "aws" {
  region = var.region
}

terraform {
  backend "s3" {
    bucket       = "srueda-blackjack-project"
    key          = "terraform/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
    encrypt      = true
  }
}