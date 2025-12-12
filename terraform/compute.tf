# Get latest Ubuntu AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
  owners = ["099720109477"] # Canonical
}

# 1. The "All-In-One" Server
# We use t3.micro which is the modern Free Tier standard.
resource "aws_instance" "app_server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro" 
  subnet_id              = aws_subnet.public[0].id # Put in public subnet for easier access
  vpc_security_group_ids = [aws_security_group.app_sg.id, aws_security_group.kafka_sg.id]
  key_name               = var.key_name

  # Give it a small disk for Docker images
  root_block_device {
    volume_size = 20 # 20GB (Free tier limit is 30GB total)
    volume_type = "gp3"
  }

  tags = { Name = "flora-all-in-one" }
}

# Output the IP so you can log in later
output "server_ip" {
  value = aws_instance.app_server.public_ip
}