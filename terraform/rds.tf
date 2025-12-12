# Database Security Group
resource "aws_security_group" "rds_sg" {
  name        = "rds-sg"
  vpc_id      = aws_vpc.main.id
  
  # Allow access from the App Server
  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id] 
  }
}

resource "aws_db_subnet_group" "main" {
  name       = "main-db-subnet-group"
  subnet_ids = aws_subnet.data[*].id
  tags = { Name = "Main DB Subnet Group" }
}

# ONE Single Database Instance for everything
resource "aws_db_instance" "main_db" {
  identifier           = "flora-main-db"
  allocated_storage    = 20
  storage_type         = "gp2"
  engine               = "postgres"
  engine_version       = "15" # standard version
  instance_class       = "db.t3.micro" # Free Tier eligible
  db_name              = "floradb"
  username             = "dbadmin"
  password             = "SecurePass123!" 
  parameter_group_name = "default.postgres15"
  skip_final_snapshot  = true
  multi_az             = false 
  publicly_accessible  = false
  
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name

  tags = { Name = "flora-main-db" }
}

output "db_endpoint" {
  value = aws_db_instance.main_db.address
}