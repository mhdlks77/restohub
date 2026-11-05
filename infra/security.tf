# three Security Groups
# This file defines the security groups for the RestoHub application. Security groups are used to control inbound and outbound traffic to the application instances.

# Security group for the alb
resource "aws_security_group" "alb" {
  name        = "restohub-alb-sg"
  description = "Security group for RestoHub ALB"
  vpc_id      = aws_vpc.restohub_vpc.id

  tags = {
    Name = "restohub-alb-sg"
  }
}

# Alb security group rules

# Traffic to or from an IP range
# ALB accepts port 80 from anywhere
resource "aws_vpc_security_group_ingress_rule" "alb_http_in" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow HTTP traffic from the Internet"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

# Traffic to or from another group
# ALB forwards traffic to the app on port 8080
resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Forward to app on port 8080"
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
  referenced_security_group_id = aws_security_group.app.id
}

# Security group for the app
resource "aws_security_group" "app" {
  name        = "restohub-app-sg"
  description = "Security group for RestoHub application"
  vpc_id      = aws_vpc.restohub_vpc.id

  tags = {
    Name = "restohub-app-sg"
  }
}

# RULES
# outbound traffic from the app to the internet is allowed on all ports
resource "aws_vpc_security_group_egress_rule" "app_all_out" {
  security_group_id = aws_security_group.app.id
  description       = "Allow all outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# allow traffic from the ALB to the app on port 8080
resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  description                  = "Allow traffic from ALB on port 8080"
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
  referenced_security_group_id = aws_security_group.alb.id
}

# Security group for the RDS database
resource "aws_security_group" "rds" {
  name        = "restohub-rds-sg"
  description = "Security group for RestoHub RDS"
  vpc_id      = aws_vpc.restohub_vpc.id

  tags = {
    Name = "restohub-rds-sg"
  }
}

# RULES
# allow traffic from the app to the RDS on port 5432
resource "aws_vpc_security_group_ingress_rule" "rds_from_app" {
  security_group_id            = aws_security_group.rds.id
  description                  = "Allow traffic from app on port 5432"
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  referenced_security_group_id = aws_security_group.app.id
}

