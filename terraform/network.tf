# The network: a VPC, one public subnet, private subnet(s), the doors in and out, and the routes.

# ---------- Example (done): the VPC, its internet gateway and the public subnet ----------
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "votingapp" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "votingapp" }
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true # servers here get a public IP
  tags                    = { Name = "votingapp-public" }
}

# ---------- TODO 1: the private side ----------
# - one or two private subnets (for example 10.0.2.0/24 and 10.0.3.0/24), same zone, map_public_ip_on_launch = false
# - an Elastic IP (aws_eip, domain = "vpc") and a NAT Gateway (aws_nat_gateway) in the PUBLIC subnet
#   (depends_on = [aws_internet_gateway.igw]). The NAT costs money every hour: destroy it every evening.

# ---------- TODO 2: the routes ----------
# - a public route table: 0.0.0.0/0 -> the internet gateway, associated with the public subnet
# - a private route table: 0.0.0.0/0 -> the NAT Gateway, associated with each private subnet
#   (aws_route_table with a route { } block, and aws_route_table_association for each subnet)
