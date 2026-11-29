variable "region" {
  type    = string
  default = "us-east-1"
}
variable "github_owner" {
  type    = string
  default = "vrabbi-backstage"
}
variable "extra_github_owners" {
  type        = list(string)
  default     = ["vrabbi"]
  description = "Other GitHub owners whose aice-* repos may deploy (e.g. the personal account the repos started in)"
}
variable "repo_prefix" {
  type        = string
  default     = "aice-"
  description = "GitHub Actions in repos matching <owner>/<prefix>* may assume the deploy role"
}
variable "cluster_name" {
  type    = string
  default = "shopflow"
}
variable "cluster_version" {
  type    = string
  default = "1.33"
}
variable "node_instance_type" {
  type    = string
  default = "t3.medium"
}
variable "presenter_principal_arn" {
  type        = string
  default     = ""
  description = "IAM principal (your user/role) that runs Backstage locally; gets EKS admin + can assume the catalog reader role. Defaults to the caller."
}
