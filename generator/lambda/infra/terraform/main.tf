# Lambda + API Gateway HTTP API for a ShopFlow service, via the platform module.
# Tags wire every resource into the Backstage catalog graph (aws-tagging-policy rule):
# Backstage's AWS ingestion turns them into owner + dependencyOf relations.
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.80" }
  }
  backend "s3" {} # bucket/key/region passed by CI: -backend-config
}

variable "region" {
  type    = string
  default = "us-east-1"
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      owner        = "__TEAM__"
      system       = "shopflow"
      dependencyOf = "component:default/__NAME__"
      managed-by   = "terraform"
      repo         = "github.com/vrabbi-backstage/__REPO__"
    }
  }
}

module "service" {
  source = "git::https://github.com/vrabbi-backstage/aice-setup.git//terraform/modules/lambda-http-service?ref=main"

  name           = "__NAME__"
  description    = "__DESCRIPTION__"
  source_file    = "${path.module}/../../dist/index.mjs"
  api_env_name   = "__API_ENV__"
  dynamodb_table = __DDB__
  environment    = __ENVIRONMENT__
}

output "api_url" {
  value = module.service.api_url
}
