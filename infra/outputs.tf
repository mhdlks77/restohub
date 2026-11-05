output "ecr_repository_url" {
  value = aws_ecr_repository.backend.repository_url
}

output "github_actions_role_arn" {
  value = aws_iam_role.github.arn
}

# VPC Outputs
output "vpc_id" {
  value = aws_vpc.restohub_vpc.id
}

output "public_subnet_ids" {
  value = aws_subnet.public_subnet[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private_subnet[*].id
}

#RDS Outputs
#rds address
output "rds_address" {
  value = aws_db_instance.rds_instance.address
}

# where the password is stored for the ECS task definition to access the RDS instance
output "rds_secret_arn" {
  value = aws_db_instance.rds_instance.master_user_secret[0].secret_arn
}

# ALB Outputs
output "alb_dns_name" {
  value = aws_lb.alb.dns_name
}