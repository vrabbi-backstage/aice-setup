# Per-service AWS resources for an EKS-hosted ShopFlow service.
# The shared cluster lives in vrabbi-backstage/aice-setup. Tags wire every resource
# into the Backstage catalog graph (see the aws-tagging-policy rule).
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
variable "cluster_name" {
  type    = string
  default = "shopflow"
}

locals {
  name = "__NAME__"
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

resource "aws_ecr_repository" "this" {
  name                 = "shopflow/${local.name}"
  image_tag_mutability = "MUTABLE"
  force_delete         = true
  image_scanning_configuration { scan_on_push = true }
}

# Workload identity for the pods (EKS Pod Identity)
resource "aws_iam_role" "pod" {
  name = "shopflow-${local.name}-pod"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })
}

resource "aws_eks_pod_identity_association" "this" {
  cluster_name    = var.cluster_name
  namespace       = "shopflow"
  service_account = local.name
  role_arn        = aws_iam_role.pod.arn
}

# Publish this service's in-cluster URL for consumers (sync-endpoints.sh -> ConfigMap)
resource "aws_ssm_parameter" "url" {
  name  = "/shopflow/apis/__API_ENV__"
  type  = "String"
  value = "http://${local.name}.shopflow.svc.cluster.local"
}

output "ecr_repository_url" {
  value = aws_ecr_repository.this.repository_url
}
