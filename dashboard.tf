################################################################################
# CloudWatch Dashboard — Portable Monitoring Overview
################################################################################

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.project_name}-overview"

  dashboard_body = jsonencode({
    widgets = [
      # --- Row 1: EC2 Metrics ---
      {
        type   = "text"
        x      = 0
        y      = 0
        width  = 24
        height = 1
        properties = {
          markdown = "# EC2 Workload Metrics"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 1
        width  = 8
        height = 6
        properties = {
          title   = "EC2 CPU Utilization"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            for i, inst in aws_instance.workload : [
              "AWS/EC2", "CPUUtilization", "InstanceId", inst.id,
              { label = "Workload-${i + 1}" }
            ]
          ]
          period = 300
        }
      },
      {
        type   = "metric"
        x      = 8
        y      = 1
        width  = 8
        height = 6
        properties = {
          title   = "EC2 Network In/Out"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = flatten([
            for i, inst in aws_instance.workload : [
              ["AWS/EC2", "NetworkIn", "InstanceId", inst.id, { label = "In-${i + 1}" }],
              ["AWS/EC2", "NetworkOut", "InstanceId", inst.id, { label = "Out-${i + 1}" }],
            ]
          ])
          period = 300
        }
      },
      {
        type   = "metric"
        x      = 16
        y      = 1
        width  = 8
        height = 6
        properties = {
          title   = "EC2 Status Check Failed"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            for i, inst in aws_instance.workload : [
              "AWS/EC2", "StatusCheckFailed", "InstanceId", inst.id,
              { label = "Workload-${i + 1}" }
            ]
          ]
          period = 300
        }
      },

      # --- Row 2: ECS Metrics ---
      {
        type   = "text"
        x      = 0
        y      = 7
        width  = 24
        height = 1
        properties = {
          markdown = "# ECS Fargate Metrics"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 8
        width  = 8
        height = 6
        properties = {
          title   = "ECS CPU Utilization"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ClusterName", aws_ecs_cluster.main.name,
            "ServiceName", aws_ecs_service.sample_app.name]
          ]
          period = 300
        }
      },
      {
        type   = "metric"
        x      = 8
        y      = 8
        width  = 8
        height = 6
        properties = {
          title   = "ECS Memory Utilization"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            ["AWS/ECS", "MemoryUtilization", "ClusterName", aws_ecs_cluster.main.name,
            "ServiceName", aws_ecs_service.sample_app.name]
          ]
          period = 300
        }
      },
      {
        type   = "metric"
        x      = 16
        y      = 8
        width  = 8
        height = 6
        properties = {
          title   = "ECS Running Task Count"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            ["ECS/ContainerInsights", "RunningTaskCount", "ClusterName", aws_ecs_cluster.main.name,
            "ServiceName", aws_ecs_service.sample_app.name]
          ]
          period = 300
        }
      },

      # --- Row 3: RDS Metrics ---
      {
        type   = "text"
        x      = 0
        y      = 14
        width  = 24
        height = 1
        properties = {
          markdown = "# RDS PostgreSQL Metrics"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 15
        width  = 8
        height = 6
        properties = {
          title   = "RDS CPU Utilization"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", aws_db_instance.main.identifier]
          ]
          period = 300
        }
      },
      {
        type   = "metric"
        x      = 8
        y      = 15
        width  = 8
        height = 6
        properties = {
          title   = "RDS Free Storage Space (GB)"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            ["AWS/RDS", "FreeStorageSpace", "DBInstanceIdentifier", aws_db_instance.main.identifier]
          ]
          period = 300
          stat   = "Average"
        }
      },
      {
        type   = "metric"
        x      = 16
        y      = 15
        width  = 8
        height = 6
        properties = {
          title   = "RDS Database Connections"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", aws_db_instance.main.identifier]
          ]
          period = 300
        }
      },

      # --- Row 4: Application Metrics ---
      {
        type   = "text"
        x      = 0
        y      = 21
        width  = 24
        height = 1
        properties = {
          markdown = "# Application Metrics"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 22
        width  = 12
        height = 6
        properties = {
          title   = "HTTP Error Rates"
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          metrics = [
            ["PortableMonitoring/Application", "HTTP5xxErrors", { label = "5xx Errors", color = "#d62728" }],
            ["PortableMonitoring/Application", "HTTP4xxErrors", { label = "4xx Errors", color = "#ff7f0e" }]
          ]
          period = 300
        }
      },
      {
        type   = "log"
        x      = 12
        y      = 22
        width  = 12
        height = 6
        properties = {
          title  = "Recent NGINX Errors"
          region = var.aws_region
          query  = "SOURCE '/monitoring-infra/ec2/nginx-error' | fields @timestamp, @message | sort @timestamp desc | limit 20"
          view   = "table"
        }
      }
    ]
  })
}
