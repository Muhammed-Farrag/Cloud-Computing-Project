resource "aws_security_group" "app_sg" {
  name        = "app-sg"
  description = "Security group for All-In-One Server"
  vpc_id      = aws_vpc.main.id

  # Allow HTTP (80)
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow SSH (22) - SO YOU CAN LOGIN
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "kafka_sg" {
  name        = "kafka-sg"
  vpc_id      = aws_vpc.main.id

  # Kafka internal communication
  ingress {
    from_port   = 9092
    to_port     = 9092
    protocol    = "tcp"
    self        = true
  }
}