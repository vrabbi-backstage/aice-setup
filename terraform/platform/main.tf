data "aws_caller_identity" "me" {}

# The caller may be an assumed-role session (e.g. IAM Identity Center / SSO:
# arn:aws:sts::<acct>:assumed-role/AWSReservedSSO_.../user). EKS access entries need the
# underlying IAM role ARN, which this data source resolves (path included).
data "aws_iam_session_context" "me" {
  arn = data.aws_caller_identity.me.arn
}
data "aws_availability_zones" "available" { state = "available" }

locals {
  account_id = data.aws_caller_identity.me.account_id
  presenter  = var.presenter_principal_arn != "" ? var.presenter_principal_arn : data.aws_iam_session_context.me.issuer_arn
  azs        = slice(data.aws_availability_zones.available.names, 0, 2)
}

# ---------------------------------------------------------------------------
# Terraform state for the service repos (used by their GitHub Actions)
# ---------------------------------------------------------------------------
resource "aws_s3_bucket" "tfstate" {
  bucket_prefix = "shopflow-tfstate-"
  force_destroy = true
}

resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket                  = aws_s3_bucket.tfstate.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ---------------------------------------------------------------------------
# GitHub Actions -> AWS via OIDC (no long-lived keys in any repo)
# ---------------------------------------------------------------------------
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

resource "aws_iam_role" "deploy" {
  name = "shopflow-github-deploy"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = { "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com" }
        # any branch / workflow_dispatch / environment of the aice-* repos, for the org and any extra owners.
        # Two subject formats: classic "repo:owner/repo:..." and GitHub's immutable-ID form
        # "repo:owner@<ownerId>/repo@<repoId>:...".
        StringLike = {
          "token.actions.githubusercontent.com:sub" = flatten([
            for o in distinct(concat([var.github_owner], var.extra_github_owners)) : [
              "repo:${o}/${var.repo_prefix}*:*",
              "repo:${o}@*/${var.repo_prefix}*:*",
            ]
          ])
        }
      }
    }]
  })
}

# Demo-grade permissions for the deploy role: what the service Terraform manages.
resource "aws_iam_role_policy" "deploy" {
  role = aws_iam_role.deploy.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["s3:ListBucket"], Resource = [aws_s3_bucket.tfstate.arn] },
      { Effect = "Allow", Action = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"], Resource = ["${aws_s3_bucket.tfstate.arn}/*"] },
      {
        Effect = "Allow"
        Action = [
          "lambda:*", "apigateway:*", "logs:*", "dynamodb:*", "ecr:*", "ssm:*Parameter*", "ssm:AddTagsToResource",
          "ssm:ListTagsForResource", "eks:DescribeCluster", "eks:*PodIdentityAssociation*", "eks:ListPodIdentityAssociations",
          "eks:TagResource"
        ]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["iam:CreateRole", "iam:DeleteRole", "iam:GetRole", "iam:TagRole", "iam:UntagRole", "iam:PassRole", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies", "iam:PutRolePolicy", "iam:GetRolePolicy", "iam:DeleteRolePolicy", "iam:AttachRolePolicy", "iam:DetachRolePolicy", "iam:ListInstanceProfilesForRole"]
        Resource = "arn:aws:iam::${local.account_id}:role/shopflow-*"
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# Backstage: read-only role used for catalog ingestion + runtime signals
# ---------------------------------------------------------------------------
resource "aws_iam_role" "backstage" {
  name = "shopflow-backstage-catalog-reader"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${local.account_id}:root" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "backstage" {
  role = aws_iam_role.backstage.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "lambda:List*", "lambda:GetFunction*", "eks:List*", "eks:Describe*", "ecr:Describe*", "ecr:List*",
        "sqs:List*", "sqs:GetQueueAttributes", "dynamodb:List*", "dynamodb:Describe*", "tag:GetResources",
        "cloudwatch:GetMetricStatistics", "cloudwatch:GetMetricData", "iam:ListAccountAliases"
      ]
      Resource = "*"
    }]
  })
}

# ---------------------------------------------------------------------------
# Network + EKS cluster shared by the EKS-hosted services
# ---------------------------------------------------------------------------
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.17"

  name                 = "shopflow"
  cidr                 = "10.42.0.0/16"
  azs                  = local.azs
  public_subnets       = ["10.42.0.0/20", "10.42.16.0/20"]
  private_subnets      = ["10.42.32.0/20", "10.42.48.0/20"]
  enable_nat_gateway   = true
  single_nat_gateway   = true
  enable_dns_hostnames = true

  public_subnet_tags  = { "kubernetes.io/role/elb" = 1 }
  private_subnet_tags = { "kubernetes.io/role/internal-elb" = 1 }
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.31"

  cluster_name                   = var.cluster_name
  cluster_version                = var.cluster_version
  cluster_endpoint_public_access = true
  vpc_id                         = module.vpc.vpc_id
  subnet_ids                     = module.vpc.private_subnets

  # Picked up by Backstage's AWS ingestion as owner/system of the cluster Resource
  cluster_tags = { owner = "platform-team", system = "shopflow" }

  cluster_addons = {
    coredns                = {}
    kube-proxy             = {}
    vpc-cni                = {}
    eks-pod-identity-agent = {}
  }

  eks_managed_node_groups = {
    default = {
      instance_types = [var.node_instance_type]
      min_size       = 2
      max_size       = 3
      desired_size   = 2
    }
  }

  authentication_mode                      = "API"
  enable_cluster_creator_admin_permissions = false
  access_entries = {
    presenter = {
      principal_arn = local.presenter
      policy_associations = {
        admin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
    github_deploy = {
      principal_arn = aws_iam_role.deploy.arn
      policy_associations = {
        edit = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"
          access_scope = { type = "namespace", namespaces = ["shopflow"] }
        }
      }
    }
    backstage = {
      principal_arn = aws_iam_role.backstage.arn
      policy_associations = {
        view = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSViewPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
  }
}
