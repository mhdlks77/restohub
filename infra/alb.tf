
#Create an ALB
resource "aws_lb" "alb" {
  name               = "restohub-alb"
  internal           = false         #reachable from the internet
  load_balancer_type = "application" #HTTP aware
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public_subnet[*].id
}

# ALB Target group
resource "aws_lb_target_group" "alb_target_group" {
  name                 = "restohub-alb-tg"
  port                 = 8080
  protocol             = "HTTP"
  target_type          = "ip" # Required for Fargate. Each container is assigned an IP.
  vpc_id               = aws_vpc.restohub_vpc.id
  deregistration_delay = 30 #seconds - faster deploys
  health_check {
    path                = "/actuator/health"
    interval            = 30 #seconds
    timeout             = 5  #seconds
    healthy_threshold   = 2
    unhealthy_threshold = 3
    matcher             = "200"
  }
}

# ALB listener
# HTTPS gets added in a later step once we have a domain and certificate
resource "aws_lb_listener" "alb_listener" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.alb_target_group.arn
  }
}
