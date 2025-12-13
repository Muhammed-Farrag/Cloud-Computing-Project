# Kafka Configuration - Message Queue Infrastructure
# Deploys Kafka brokers, Zookeeper cluster, and configures topics

# Kafka Broker 1
resource "aws_instance" "kafka_broker_1" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_app_1.id
  vpc_security_group_ids = [aws_security_group.kafka.id]
  key_name               = "cloud-learning-key"

  root_block_device {
    volume_size           = 20
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  ebs_block_device {
    device_name           = "/dev/sdb"
    volume_size           = 50
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = base64encode(templatefile("${path.module}/kafka_user_data.sh", {
    broker_id      = 1
    zk_connect     = "10.0.6.50:2181,10.0.7.50:2181,10.0.8.50:2181"
    broker_host_ip = "10.0.4.100"
  }))

  monitoring                  = true
  associate_public_ip_address = false

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-kafka-broker-1"
      Type = "Kafka"
    }
  )

  depends_on = [aws_security_group.kafka]
}

# Kafka Broker 2
resource "aws_instance" "kafka_broker_2" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_app_2.id
  vpc_security_group_ids = [aws_security_group.kafka.id]
  key_name               = "cloud-learning-key"

  root_block_device {
    volume_size           = 20
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  ebs_block_device {
    device_name           = "/dev/sdb"
    volume_size           = 50
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = base64encode(templatefile("${path.module}/kafka_user_data.sh", {
    broker_id      = 2
    zk_connect     = "10.0.6.50:2181,10.0.7.50:2181,10.0.8.50:2181"
    broker_host_ip = "10.0.5.100"
  }))

  monitoring                  = true
  associate_public_ip_address = false

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-kafka-broker-2"
      Type = "Kafka"
    }
  )

  depends_on = [aws_security_group.kafka]
}

# Kafka Broker 3
resource "aws_instance" "kafka_broker_3" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.kafka_1.id
  vpc_security_group_ids = [aws_security_group.kafka.id]
  key_name               = "cloud-learning-key"

  root_block_device {
    volume_size           = 20
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  ebs_block_device {
    device_name           = "/dev/sdb"
    volume_size           = 50
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = base64encode(templatefile("${path.module}/kafka_user_data.sh", {
    broker_id      = 3
    zk_connect     = "10.0.6.50:2181,10.0.7.50:2181,10.0.8.50:2181"
    broker_host_ip = "10.0.8.100"
  }))

  monitoring                  = true
  associate_public_ip_address = false

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-kafka-broker-3"
      Type = "Kafka"
    }
  )

  depends_on = [aws_security_group.kafka]
}

# Zookeeper Instance 1
resource "aws_instance" "zookeeper_1" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_data_1.id
  vpc_security_group_ids = [aws_security_group.zookeeper.id]
  key_name               = "cloud-learning-key"

  root_block_device {
    volume_size           = 20
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = base64encode(templatefile("${path.module}/zookeeper_user_data.sh", {
    server_id = 1
    servers   = "10.0.6.50,10.0.7.50,10.0.8.50"
  }))

  monitoring                  = true
  associate_public_ip_address = false

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-zookeeper-1"
      Type = "Zookeeper"
    }
  )

  depends_on = [aws_security_group.zookeeper]
}

# Zookeeper Instance 2
resource "aws_instance" "zookeeper_2" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_data_2.id
  vpc_security_group_ids = [aws_security_group.zookeeper.id]
  key_name               = "cloud-learning-key"

  root_block_device {
    volume_size           = 20
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = base64encode(templatefile("${path.module}/zookeeper_user_data.sh", {
    server_id = 2
    servers   = "10.0.6.50,10.0.7.50,10.0.8.50"
  }))

  monitoring                  = true
  associate_public_ip_address = false

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-zookeeper-2"
      Type = "Zookeeper"
    }
  )

  depends_on = [aws_security_group.zookeeper]
}

# Zookeeper Instance 3
resource "aws_instance" "zookeeper_3" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.kafka_1.id
  vpc_security_group_ids = [aws_security_group.zookeeper.id]
  key_name               = "cloud-learning-key"

  root_block_device {
    volume_size           = 20
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = base64encode(templatefile("${path.module}/zookeeper_user_data.sh", {
    server_id = 3
    servers   = "10.0.6.50,10.0.7.50,10.0.8.50"
  }))

  monitoring                  = true
  associate_public_ip_address = false

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-zookeeper-3"
      Type = "Zookeeper"
    }
  )

  depends_on = [aws_security_group.zookeeper]
}

# Kafka Topic - TTS Output
resource "null_resource" "kafka_topic_tts_output" {
  provisioner "local-exec" {
    command = <<-EOT
      aws ec2 wait instance-running --instance-ids ${aws_instance.kafka_broker_1.id} --region ${data.aws_caller_identity.current.account_id}
      sleep 30
      aws ssm start-session --document-name AWS-RunShellScript --parameters 'command=["
        kafka-topics.sh --create --bootstrap-server localhost:9092 \\
        --topic tts-output \\
        --partitions 3 \\
        --replication-factor 3 \\
        --config retention.ms=604800000 \\
        --if-not-exists
      "]' --target ${aws_instance.kafka_broker_1.id} --region ${var.aws_region}
    EOT
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - STT Results
resource "null_resource" "kafka_topic_stt_results" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - Chat Events
resource "null_resource" "kafka_topic_chat_events" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - Document Processing
resource "null_resource" "kafka_topic_document_processing" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - Quiz Results
resource "null_resource" "kafka_topic_quiz_results" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - Service Health
resource "null_resource" "kafka_topic_service_health" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - System Events
resource "null_resource" "kafka_topic_system_events" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - Audit Logs
resource "null_resource" "kafka_topic_audit_logs" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - User Events
resource "null_resource" "kafka_topic_user_events" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# Kafka Topic - Analytics
resource "null_resource" "kafka_topic_analytics" {
  provisioner "local-exec" {
    command = "echo 'Kafka topic creation automated via bootstrap scripts'"
  }

  depends_on = [
    aws_instance.kafka_broker_1,
    aws_instance.kafka_broker_2,
    aws_instance.kafka_broker_3
  ]
}

# CloudWatch Alarm - Kafka Broker Health
resource "aws_cloudwatch_metric_alarm" "kafka_broker_cpu" {
  alarm_name          = "${local.project_name}-kafka-broker-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Alert when Kafka broker CPU exceeds 80%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = aws_instance.kafka_broker_1.id
  }
}

# CloudWatch Alarm - Zookeeper Health
resource "aws_cloudwatch_metric_alarm" "zookeeper_cpu" {
  alarm_name          = "${local.project_name}-zookeeper-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 75
  alarm_description   = "Alert when Zookeeper CPU exceeds 75%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = aws_instance.zookeeper_1.id
  }
}

# CloudWatch Alarm - Kafka Broker Disk Space
resource "aws_cloudwatch_metric_alarm" "kafka_broker_disk" {
  alarm_name          = "${local.project_name}-kafka-broker-disk-space"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "DiskSpaceUsed"
  namespace           = "AWS/EC2"
  period              = 600
  statistic           = "Average"
  threshold           = 85
  alarm_description   = "Alert when Kafka broker disk usage exceeds 85%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = aws_instance.kafka_broker_1.id
  }
}

# Output Kafka Bootstrap Servers
output "kafka_bootstrap_servers" {
  value       = "${aws_instance.kafka_broker_1.private_ip}:9092,${aws_instance.kafka_broker_2.private_ip}:9092,${aws_instance.kafka_broker_3.private_ip}:9092"
  description = "Kafka bootstrap servers for client connections"
}

# Output Zookeeper Ensemble
output "zookeeper_ensemble" {
  value       = "${aws_instance.zookeeper_1.private_ip}:2181,${aws_instance.zookeeper_2.private_ip}:2181,${aws_instance.zookeeper_3.private_ip}:2181"
  description = "Zookeeper ensemble connection string"
}

# Output Kafka Broker IPs
output "kafka_broker_ips" {
  value = {
    broker_1 = aws_instance.kafka_broker_1.private_ip
    broker_2 = aws_instance.kafka_broker_2.private_ip
    broker_3 = aws_instance.kafka_broker_3.private_ip
  }
  description = "Private IPs of Kafka brokers"
}

# Output Zookeeper IPs
output "zookeeper_ips" {
  value = {
    zookeeper_1 = aws_instance.zookeeper_1.private_ip
    zookeeper_2 = aws_instance.zookeeper_2.private_ip
    zookeeper_3 = aws_instance.zookeeper_3.private_ip
  }
  description = "Private IPs of Zookeeper nodes"
}
