output "account_id" { value = local.account_id }
output "region" { value = var.region }
output "tf_state_bucket" { value = aws_s3_bucket.tfstate.bucket }
output "deploy_role_arn" { value = aws_iam_role.deploy.arn }
output "backstage_role_name" { value = aws_iam_role.backstage.name }
output "backstage_role_arn" { value = aws_iam_role.backstage.arn }
output "cluster_name" { value = module.eks.cluster_name }
output "cluster_endpoint" { value = module.eks.cluster_endpoint }
output "cluster_ca" {
  value     = module.eks.cluster_certificate_authority_data
  sensitive = true
}
