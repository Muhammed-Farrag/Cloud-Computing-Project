# Launch Template for Container/Kubernetes Cluster Hosts
resource "aws_launch_template" "container_host" {
  name_prefix   = "container-host-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size           = 20
      volume_type           = "gp3"
      iops                  = 3000
      throughput            = 125
      delete_on_termination = true
      encrypted             = true
    }
  }

  iam_instance_profile {
    arn = aws_iam_instance_profile.app_profile.arn
  }

  key_name = var.key_name

  monitoring {
    enabled = true
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "container-host"
      Environment = var.environment
      Service     = "container"
      Project     = "CloudLearningPlatform"
    }
  }

  tag_specifications {
    resource_type = "volume"
    tags = {
      Name        = "container-host-volume"
      Environment = var.environment
      Project     = "CloudLearningPlatform"
    }
  }

  user_data = base64encode(<<-EOF
              #!/bin/bash
              set -e
              apt-get update
              apt-get install -y \
                docker.io \
                docker-compose \
                curl \
                wget \
                git \
                htop
              
              # Start Docker daemon
              systemctl start docker
              systemctl enable docker
              
              # Add ubuntu user to docker group
              usermod -aG docker ubuntu
              
              echo "Container host initialization complete"
              EOF
  )

  lifecycle {
    create_before_destroy = true
  }
}

# Launch Template for Kafka Broker Nodes
resource "aws_launch_template" "kafka_broker" {
  name_prefix   = "kafka-broker-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size           = 20
      volume_type           = "gp3"
      iops                  = 3000
      throughput            = 125
      delete_on_termination = true
      encrypted             = true
    }
  }

  # Additional volume for Kafka message persistence
  block_device_mappings {
    device_name = "/dev/sdf"
    ebs {
      volume_size           = 50
      volume_type           = "gp3"
      iops                  = 3000
      throughput            = 125
      delete_on_termination = true
      encrypted             = true
    }
  }

  iam_instance_profile {
    arn = aws_iam_instance_profile.app_profile.arn
  }

  key_name = var.key_name

  monitoring {
    enabled = true
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "kafka-broker"
      Environment = var.environment
      Service     = "kafka"
      Project     = "CloudLearningPlatform"
    }
  }

  tag_specifications {
    resource_type = "volume"
    tags = {
      Name        = "kafka-broker-volume"
      Environment = var.environment
      Project     = "CloudLearningPlatform"
    }
  }

  user_data = base64encode(<<-EOF
              #!/bin/bash
              set -e
              apt-get update
              apt-get install -y \
                openjdk-11-jdk \
                curl \
                wget \
                git \
                htop
              
              # Create directories for Kafka data
              mkdir -p /kafka-logs
              chmod 755 /kafka-logs
              
              # Format and mount secondary volume (if it exists)
              if [ -e /dev/nvme1n1 ]; then
                mkfs.ext4 /dev/nvme1n1
                mount /dev/nvme1n1 /kafka-logs
                echo "/dev/nvme1n1 /kafka-logs ext4 defaults 0 0" >> /etc/fstab
              fi
              
              echo "Kafka broker initialization complete"
              EOF
  )

  lifecycle {
    create_before_destroy = true
  }
}

# Launch Template for Zookeeper Ensemble Nodes
resource "aws_launch_template" "zookeeper" {
  name_prefix   = "zookeeper-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size           = 10
      volume_type           = "gp3"
      iops                  = 3000
      throughput            = 125
      delete_on_termination = true
      encrypted             = true
    }
  }

  iam_instance_profile {
    arn = aws_iam_instance_profile.app_profile.arn
  }

  key_name = var.key_name

  monitoring {
    enabled = true
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "zookeeper"
      Environment = var.environment
      Service     = "zookeeper"
      Project     = "CloudLearningPlatform"
    }
  }

  tag_specifications {
    resource_type = "volume"
    tags = {
      Name        = "zookeeper-volume"
      Environment = var.environment
      Project     = "CloudLearningPlatform"
    }
  }

  user_data = base64encode(<<-EOF
              #!/bin/bash
              set -e
              apt-get update
              apt-get install -y \
                openjdk-11-jdk \
                curl \
                wget \
                git \
                htop
              
              # Create directories for Zookeeper data
              mkdir -p /var/lib/zookeeper
              chmod 755 /var/lib/zookeeper
              
              echo "Zookeeper initialization complete"
              EOF
  )

  lifecycle {
    create_before_destroy = true
  }
}

# EC2 Instances for Container Hosts (3 instances across 2 AZs)
resource "aws_instance" "container_host" {
  count                   = 3
  launch_template {
    id      = aws_launch_template.container_host.id
    version = "$Latest"
  }
  subnet_id               = aws_subnet.private[count.index % length(aws_subnet.private)].id
  vpc_security_group_ids  = [aws_security_group.app_sg.id]

  tags = {
    Name = "container-host-${count.index + 1}"
  }

  depends_on = [
    aws_security_group.app_sg
  ]
}

# EC2 Instances for Kafka Brokers (3 instances across 2 AZs)
resource "aws_instance" "kafka_broker" {
  count                   = 3
  launch_template {
    id      = aws_launch_template.kafka_broker.id
    version = "$Latest"
  }
  subnet_id               = aws_subnet.kafka[count.index % length(aws_subnet.kafka)].id
  vpc_security_group_ids  = [aws_security_group.kafka_sg.id]

  tags = {
    Name = "kafka-broker-${count.index + 1}"
  }

  depends_on = [
    aws_security_group.kafka_sg
  ]
}

# EC2 Instances for Zookeeper (3 instances across 2 AZs)
resource "aws_instance" "zookeeper" {
  count                   = 3
  launch_template {
    id      = aws_launch_template.zookeeper.id
    version = "$Latest"
  }
  subnet_id               = aws_subnet.kafka[count.index % length(aws_subnet.kafka)].id
  vpc_security_group_ids  = [aws_security_group.kafka_sg.id]

  tags = {
    Name = "zookeeper-${count.index + 1}"
  }

  depends_on = [
    aws_security_group.kafka_sg
  ]
}

# Outputs
output "container_host_ips" {
  description = "Private IPs of container host instances"
  value       = [for instance in aws_instance.container_host : instance.private_ip]
}

# Renamed to avoid conflict with kafka.tf
output "lt_kafka_broker_ips" {
  description = "Private IPs of Kafka broker instances (from launch template)"
  value       = [for instance in aws_instance.kafka_broker : instance.private_ip]
}

# Renamed to avoid conflict with kafka.tf
output "lt_zookeeper_ips" {
  description = "Private IPs of Zookeeper instances (from launch template)"
  value       = [for instance in aws_instance.zookeeper : instance.private_ip]
}

output "container_host_ids" {
  description = "Instance IDs of container hosts"
  value       = [for instance in aws_instance.container_host : instance.id]
}

output "lt_kafka_broker_ids" {
  description = "Instance IDs of Kafka brokers (from launch template)"
  value       = [for instance in aws_instance.kafka_broker : instance.id]
}

output "lt_zookeeper_ids" {
  description = "Instance IDs of Zookeeper instances (from launch template)"
  value       = [for instance in aws_instance.zookeeper : instance.id]
}

