################################################################################
# VPC Outputs
################################################################################

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = aws_subnet.private[*].id
}

################################################################################
# EC2 Outputs
################################################################################

output "ec2_instance_ids" {
  description = "IDs of EC2 workload instances"
  value       = aws_instance.workload[*].id
}

output "ec2_public_ips" {
  description = "Public IPs of EC2 workload instances"
  value       = aws_instance.workload[*].public_ip
}

################################################################################
# ECS Outputs
################################################################################

output "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  value       = aws_ecs_cluster.main.name
}

output "ecs_cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.main.arn
}

output "ecs_service_name" {
  description = "Name of the ECS service"
  value       = aws_ecs_service.sample_app.name
}

################################################################################
# RDS Outputs
################################################################################

output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = aws_db_instance.main.endpoint
}

output "rds_instance_id" {
  description = "RDS instance identifier"
  value       = aws_db_instance.main.identifier
}

################################################################################
# Monitoring Outputs
################################################################################

output "sns_topic_arn" {
  description = "ARN of the SNS alerts topic"
  value       = aws_sns_topic.alerts.arn
}

output "cloudwatch_dashboard_url" {
  description = "URL to the CloudWatch dashboard"
  value       = "https://${var.aws_region}.console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:name=${aws_cloudwatch_dashboard.main.dashboard_name}"
}

output "cloudwatch_log_groups" {
  description = "CloudWatch log group names"
  value = {
    ec2_nginx_access = aws_cloudwatch_log_group.ec2_nginx_access.name
    ec2_nginx_error  = aws_cloudwatch_log_group.ec2_nginx_error.name
    ec2_system       = aws_cloudwatch_log_group.ec2_system.name
    ecs_app          = aws_cloudwatch_log_group.ecs_app.name
  }
}
