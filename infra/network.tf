# Look up available zones in ca-central-1 dynamically
data "aws_availability_zones" "available" {
  state = "available"
}

# Create a VPC
resource "aws_vpc" "restohub_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "restohub-vpc"
  }
}

# Create the internet gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.restohub_vpc.id

  tags = {
    Name = "restohub-igw"
  }
}

# create  2 public subnets, one per zone
resource "aws_subnet" "public_subnet" {
  count             = 2
  vpc_id            = aws_vpc.restohub_vpc.id
  cidr_block        = cidrsubnet(aws_vpc.restohub_vpc.cidr_block, 8, count.index)
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "restohub-public-subnet-${count.index}"
  }
}

# Create 2 private subnets that will hold RDS
resource "aws_subnet" "private_subnet" {
  count             = 2
  vpc_id            = aws_vpc.restohub_vpc.id
  cidr_block        = cidrsubnet(aws_vpc.restohub_vpc.cidr_block, 8, count.index + 10)
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "restohub-private-subnet-${count.index}"
  }
}

# Create route table with 2 route table associations, one for each public subnet
resource "aws_route_table" "public_route_table" {
  vpc_id = aws_vpc.restohub_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "restohub-public-route-table"
  }
}

resource "aws_route_table_association" "public_route_table_association" {
  count          = 2
  subnet_id      = aws_subnet.public_subnet[count.index].id
  route_table_id = aws_route_table.public_route_table.id
}