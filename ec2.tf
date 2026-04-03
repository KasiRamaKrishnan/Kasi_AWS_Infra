################################################################################
# Latest Amazon Linux 2023 AMI
################################################################################

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

################################################################################
# User data script — installs CloudWatch agent + a sample NGINX workload
################################################################################

locals {
  ec2_user_data = <<-EOT
    #!/bin/bash
    set -e

    # Install CloudWatch Agent
    yum install -y amazon-cloudwatch-agent

    # Install and start NGINX as sample workload
    yum install -y nginx
    systemctl enable nginx
    systemctl start nginx

    # Install stress tool for generating test metrics
    yum install -y stress-ng

    # Configure CloudWatch Agent
    cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<'CW_CONFIG'
    {
      "agent": {
        "metrics_collection_interval": 60,
        "run_as_user": "root"
      },
      "metrics": {
        "namespace": "PortableMonitoring/EC2",
        "append_dimensions": {
          "InstanceId": "$${aws:InstanceId}",
          "AutoScalingGroupName": "$${aws:AutoScalingGroupName}"
        },
        "metrics_collected": {
          "cpu": {
            "measurement": ["cpu_usage_idle", "cpu_usage_user", "cpu_usage_system"],
            "totalcpu": true
          },
          "mem": {
            "measurement": ["mem_used_percent", "mem_available_percent"]
          },
          "disk": {
            "measurement": ["used_percent"],
            "resources": ["/"]
          },
          "net": {
            "measurement": ["bytes_sent", "bytes_recv"],
            "resources": ["eth0"]
          }
        }
      },
      "logs": {
        "logs_collected": {
          "files": {
            "collect_list": [
              {
                "file_path": "/var/log/nginx/access.log",
                "log_group_name": "/monitoring-infra/ec2/nginx-access",
                "log_stream_name": "{instance_id}",
                "retention_in_days": 7
              },
              {
                "file_path": "/var/log/nginx/error.log",
                "log_group_name": "/monitoring-infra/ec2/nginx-error",
                "log_stream_name": "{instance_id}",
                "retention_in_days": 7
              },
              {
                "file_path": "/var/log/messages",
                "log_group_name": "/monitoring-infra/ec2/system",
                "log_stream_name": "{instance_id}",
                "retention_in_days": 7
              }
            ]
          }
        }
      }
    }
    CW_CONFIG

    # Start CloudWatch Agent
    /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
      -a fetch-config \
      -m ec2 \
      -s \
      -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
  EOT
}

################################################################################
# EC2 Instances (2 sample workloads across AZs)
################################################################################

resource "aws_instance" "workload" {
  count                  = 2
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.ec2_instance_type
  subnet_id              = data.aws_subnets.default.ids[count.index]
  vpc_security_group_ids = [aws_security_group.ec2.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_monitoring.name

  user_data = base64encode(local.ec2_user_data)

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # IMDSv2
  }

  tags = {
    Name     = "${var.project_name}-workload-${count.index + 1}"
    Workload = "sample-nginx"
  }
}
