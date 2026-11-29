terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.80" }
  }
  # Platform state stays local to the presenter's machine (setup/terraform/platform/terraform.tfstate).
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      owner      = "platform-team"
      system     = "developer-platform"
      managed-by = "terraform"
      repo       = "github.com/vrabbi-backstage/aice-setup"
    }
  }
}
