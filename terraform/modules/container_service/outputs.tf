# Outputs for container service module

output "asg_id" {
  description = "ID of the Auto Scaling Group"
  value       = aws_autoscaling_group.container_asg.id
}

output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.container_asg.name
}

output "launch_template_id" {
  description = "ID of the launch template"
  value       = aws_launch_template.container_hosts.id
}

output "launch_template_latest_version" {
  description = "Latest version of the launch template"
  value       = aws_launch_template.container_hosts.latest_version_number
}

output "scale_up_policy_arn" {
  description = "ARN of scale up policy"
  value       = aws_autoscaling_policy.scale_up.arn
}

output "scale_down_policy_arn" {
  description = "ARN of scale down policy"
  value       = aws_autoscaling_policy.scale_down.arn
}
