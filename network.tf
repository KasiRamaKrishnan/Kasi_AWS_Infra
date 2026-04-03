################################################################################
# Use Default VPC and Subnets
################################################################################

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

data "aws_subnet" "selected" {
  count = min(length(var.availability_zones), length(data.aws_subnets.default.ids))
  id    = data.aws_subnets.default.ids[count.index]
}
