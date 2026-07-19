# assignment-db-credentials: single source of truth for the app's DB connection
# info. EC2 instances read this at boot instead of having credentials baked into
# an AMI or passed in plaintext user-data.
resource "aws_secretsmanager_secret" "db" {
  name        = var.secret_name
  description = "RDS connection details for the event-ticketing app (${var.name_prefix} sandbox)"

  tags = {
    Name = var.secret_name
  }
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string = jsonencode({
    host     = var.db_host
    port     = var.db_port
    dbname   = var.db_name
    username = var.db_username
    password = var.db_password
  })
}

# The Academy Lab account doesn't allow creating new IAM roles, but attaching an
# additional inline policy to the existing LabRole (behind LabInstanceProfile) is
# permitted. This grants EC2 instances read-only access to just this one secret.
data "aws_iam_role" "lab" {
  name = var.lab_role_name
}

resource "aws_iam_role_policy" "retrieve_db_secret" {
  name = "${var.name_prefix}-secrets-access"
  role = data.aws_iam_role.lab.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "RetrieveDbSecret"
        Effect   = "Allow"
        Action   = "secretsmanager:GetSecretValue"
        Resource = aws_secretsmanager_secret.db.arn
      }
    ]
  })
}
