# Platform module: a Node.js Lambda behind an API Gateway HTTP API.
# Golden-path services call it from infra/terraform/main.tf. Tags come from the
# caller's provider default_tags (owner/system/dependencyOf), which is what lets
# Backstage's AWS ingestion attach these resources to the right component.
terraform {
  required_providers {
    aws     = { source = "hashicorp/aws", version = "~> 5.80" }
    archive = { source = "hashicorp/archive", version = "~> 2.6" }
  }
}

variable "name" { type = string }
variable "description" {
  type    = string
  default = ""
}
variable "source_file" {
  type        = string
  description = "Path to the bundled handler (dist/index.mjs)"
}
variable "api_env_name" {
  type        = string
  description = "Env var consumers use for this API, e.g. NOTIFICATIONS_API_URL; published to SSM /shopflow/apis/<name>"
}
variable "environment" {
  type    = map(string)
  default = {}
}
variable "dynamodb_table" {
  type        = string
  default     = null
  description = "Optional DynamoDB table name to create and grant access to (exposed as TABLE_NAME)"
}
variable "memory_size" {
  type    = number
  default = 256
}
variable "timeout" {
  type    = number
  default = 10
}

data "archive_file" "bundle" {
  type        = "zip"
  source_file = var.source_file
  output_path = "${path.root}/.terraform/${var.name}.zip"
}

resource "aws_iam_role" "fn" {
  name = "shopflow-${var.name}-lambda"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "lambda.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
}

resource "aws_iam_role_policy_attachment" "logs" {
  role       = aws_iam_role.fn.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_dynamodb_table" "this" {
  count        = var.dynamodb_table == null ? 0 : 1
  name         = var.dynamodb_table
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "pk"
  range_key    = "sk"
  attribute {
    name = "pk"
    type = "S"
  }
  attribute {
    name = "sk"
    type = "S"
  }
}

resource "aws_iam_role_policy" "ddb" {
  count = var.dynamodb_table == null ? 0 : 1
  role  = aws_iam_role.fn.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem", "dynamodb:Query", "dynamodb:DeleteItem"]
      Resource = [aws_dynamodb_table.this[0].arn]
    }]
  })
}

resource "aws_cloudwatch_log_group" "fn" {
  name              = "/aws/lambda/${var.name}"
  retention_in_days = 14
}

resource "aws_lambda_function" "this" {
  function_name    = var.name
  description      = var.description
  role             = aws_iam_role.fn.arn
  runtime          = "nodejs22.x"
  architectures    = ["arm64"]
  handler          = "index.handler"
  filename         = data.archive_file.bundle.output_path
  source_code_hash = data.archive_file.bundle.output_base64sha256
  memory_size      = var.memory_size
  timeout          = var.timeout
  environment {
    variables = merge(var.environment, var.dynamodb_table == null ? {} : { TABLE_NAME = var.dynamodb_table })
  }
  depends_on = [aws_cloudwatch_log_group.fn]
}

resource "aws_apigatewayv2_api" "http" {
  name          = var.name
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "lambda" {
  api_id                 = aws_apigatewayv2_api.http.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.this.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "proxy" {
  api_id    = aws_apigatewayv2_api.http.id
  route_key = "$default"
  target    = "integrations/${aws_apigatewayv2_integration.lambda.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.http.id
  name        = "$default"
  auto_deploy = true
}

resource "aws_lambda_permission" "apigw" {
  statement_id  = "AllowAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.this.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.http.execution_arn}/*/*"
}

# Consumers resolve <NAME>_API_URL from here (see the API entity's aice.io/base-url-env)
resource "aws_ssm_parameter" "url" {
  name  = "/shopflow/apis/${var.api_env_name}"
  type  = "String"
  value = trimsuffix(aws_apigatewayv2_stage.default.invoke_url, "/")
}

output "api_url" {
  value = trimsuffix(aws_apigatewayv2_stage.default.invoke_url, "/")
}
output "function_name" {
  value = aws_lambda_function.this.function_name
}
output "function_arn" {
  value = aws_lambda_function.this.arn
}
