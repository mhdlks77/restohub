
# subnet group for RDS
resource "aws_db_subnet_group" "rds_subnet_group" {
  name       = "restohub-rds-subnet-group"
  subnet_ids = aws_subnet.private_subnet[*].id

  tags = {
    Name = "restohub-rds-subnet-group"
  }
}

# rds instance
resource "aws_db_instance" "rds_instance" {
  instance_class              = "db.t4g.micro" #cheap option for testing, can be changed to db.t3.small or db.t3.medium for production
  engine                      = "postgres"
  engine_version              = "17"
  identifier                  = "restohub-db"
  allocated_storage           = 20 #GB
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "restohub"
  username                    = "restohub"
  manage_master_user_password = true #Aws generates a password for the master user and stores it in AWS Secrets Manager
  db_subnet_group_name        = aws_db_subnet_group.rds_subnet_group.name
  vpc_security_group_ids      = [aws_security_group.rds.id]
  publicly_accessible         = false
  multi_az                    = false
  skip_final_snapshot         = true
}