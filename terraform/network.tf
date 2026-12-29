# --- RESOURCES DECLARATION ---

# --- VPC AND SUBNETS ---

resource "aws_vpc" "blackjack_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = {
    "Name"       = "blackjack-vpc"
    "managed-by" = "terraform"
  }
}

resource "aws_subnet" "priv_subnet_1" {
  vpc_id                  = aws_vpc.blackjack_vpc.id
  cidr_block              = var.priv_subnet_1_cidr
  availability_zone       = "${var.region}a"
  map_public_ip_on_launch = false
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"                                    = "blackjack-private1"
    "managed-by"                              = "terraform"
    "kubernetes.io/role/internal-elb"         = "1"
    "kubernetes.io/cluster/blackjack-cluster" = "shared"
  }
}

resource "aws_subnet" "priv_subnet_2" {
  vpc_id                  = aws_vpc.blackjack_vpc.id
  cidr_block              = var.priv_subnet_2_cidr
  availability_zone       = "${var.region}b"
  map_public_ip_on_launch = false
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"                                    = "blackjack-private2"
    "managed-by"                              = "terraform"
    "kubernetes.io/role/internal-elb"         = "1"
    "kubernetes.io/cluster/blackjack-cluster" = "shared"
  }
}

resource "aws_subnet" "priv_subnet_3" {
  vpc_id                  = aws_vpc.blackjack_vpc.id
  cidr_block              = var.priv_subnet_3_cidr
  availability_zone       = "${var.region}c"
  map_public_ip_on_launch = false
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"                                    = "blackjack-private3"
    "managed-by"                              = "terraform"
    "kubernetes.io/role/internal-elb"         = "1"
    "kubernetes.io/cluster/blackjack-cluster" = "shared"
  }
}

resource "aws_subnet" "pub_subnet_1" {
  vpc_id                  = aws_vpc.blackjack_vpc.id
  cidr_block              = var.pub_subnet_1_cidr
  availability_zone       = "${var.region}a"
  map_public_ip_on_launch = true
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"                                    = "blackjack-public1"
    "managed-by"                              = "terraform"
    "kubernetes.io/role/elb"                  = "1"
    "kubernetes.io/cluster/blackjack-cluster" = "shared"
  }
}

resource "aws_subnet" "pub_subnet_2" {
  vpc_id                  = aws_vpc.blackjack_vpc.id
  cidr_block              = var.pub_subnet_2_cidr
  availability_zone       = "${var.region}b"
  map_public_ip_on_launch = true
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"                                    = "blackjack-public2"
    "managed-by"                              = "terraform"
    "kubernetes.io/role/elb"                  = "1"
    "kubernetes.io/cluster/blackjack-cluster" = "shared"
  }
}

resource "aws_subnet" "pub_subnet_3" {
  vpc_id                  = aws_vpc.blackjack_vpc.id
  cidr_block              = var.pub_subnet_3_cidr
  availability_zone       = "${var.region}c"
  map_public_ip_on_launch = true
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"                                    = "blackjack-public3"
    "managed-by"                              = "terraform"
    "kubernetes.io/role/elb"                  = "1"
    "kubernetes.io/cluster/blackjack-cluster" = "shared"
  }
}

# --- ROUTE TABLES ---

resource "aws_route_table" "priv_route_table" {
  vpc_id = aws_vpc.blackjack_vpc.id
  route = [
    {
      cidr_block                 = "0.0.0.0/0"
      nat_gateway_id             = aws_nat_gateway.nat.id
      gateway_id                 = null
      vpc_peering_connection_id  = null
      local_gateway_id           = null
      carrier_gateway_id         = null
      core_network_arn           = null
      destination_prefix_list_id = null
      egress_only_gateway_id     = null
      ipv6_cidr_block            = null
      network_interface_id       = null
      transit_gateway_id         = null
      vpc_endpoint_id            = null
    }
  ]
  depends_on = [
    aws_nat_gateway.nat
  ]
  tags = {
    "Name"       = "blackjack-rtb-private"
    "managed-by" = "terraform"
  }
}

resource "aws_route_table" "pub_route_table" {
  vpc_id = aws_vpc.blackjack_vpc.id
  route = [
    {
      cidr_block                 = "0.0.0.0/0"
      gateway_id                 = aws_internet_gateway.igw.id
      nat_gateway_id             = null
      vpc_peering_connection_id  = null
      local_gateway_id           = null
      carrier_gateway_id         = null
      core_network_arn           = null
      destination_prefix_list_id = null
      egress_only_gateway_id     = null
      ipv6_cidr_block            = null
      network_interface_id       = null
      transit_gateway_id         = null
      vpc_endpoint_id            = null
    }
  ]
  depends_on = [
    aws_internet_gateway.igw
  ]
  tags = {
    "Name"       = "blackjack-rtb-public"
    "managed-by" = "terraform"
  }
}

# --- INTERNET GATEWAY AND NAT GATEWAY ---

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.blackjack_vpc.id
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"       = "blackjack-igw"
    "managed-by" = "terraform"
  }
}

resource "aws_nat_gateway" "nat" {
  subnet_id         = aws_subnet.pub_subnet_1.id
  allocation_id     = aws_eip.nat_eip.id
  connectivity_type = "public"
  depends_on = [
    aws_subnet.pub_subnet_1,
    aws_eip.nat_eip,
    aws_internet_gateway.igw
  ]
  tags = {
    "Name"       = "blackjack-nat"
    "managed-by" = "terraform"
  }
}

# --- SECURITY GROUPS ---

resource "aws_security_group" "default_sg" {
  vpc_id      = aws_vpc.blackjack_vpc.id
  name        = "default"
  description = "default VPC security group"
  ingress = [
    {
      from_port        = 80
      to_port          = 80
      protocol         = "tcp"
      cidr_blocks      = ["0.0.0.0/0"]
      self             = false
      description      = "HTTP"
      ipv6_cidr_blocks = []
      prefix_list_ids  = []
      security_groups  = []
    },
    {
      from_port        = 0
      to_port          = 0
      protocol         = "-1"
      cidr_blocks      = ["${var.vpc_cidr}"]
      self             = false
      description      = "VPC"
      ipv6_cidr_blocks = []
      prefix_list_ids  = []
      security_groups  = []
    },
    {
      from_port        = 0
      to_port          = 0
      protocol         = "-1"
      cidr_blocks      = []
      self             = true
      description      = ""
      ipv6_cidr_blocks = []
      prefix_list_ids  = []
      security_groups  = []
    }
  ]
  egress = [
    {
      from_port        = 0
      to_port          = 0
      protocol         = "-1"
      cidr_blocks      = ["0.0.0.0/0"]
      self             = false
      description      = ""
      ipv6_cidr_blocks = []
      prefix_list_ids  = []
      security_groups  = []
    }
  ]
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"       = "blackjack-sg"
    "managed-by" = "terraform"
  }
}

# --- OTHER RESOURCES ---

resource "aws_eip" "nat_eip" {
  domain = "vpc"
  depends_on = [
    aws_vpc.blackjack_vpc
  ]
  tags = {
    "Name"       = "blackjack-eip"
    "managed-by" = "terraform"
  }
}

resource "aws_route_table_association" "priv_subnet_1_association" {
  subnet_id      = aws_subnet.priv_subnet_1.id
  route_table_id = aws_route_table.priv_route_table.id
  depends_on = [
    aws_subnet.priv_subnet_1,
    aws_route_table.priv_route_table
  ]
}

resource "aws_route_table_association" "priv_subnet_2_association" {
  subnet_id      = aws_subnet.priv_subnet_2.id
  route_table_id = aws_route_table.priv_route_table.id
  depends_on = [
    aws_subnet.priv_subnet_2,
    aws_route_table.priv_route_table
  ]
}

resource "aws_route_table_association" "priv_subnet_3_association" {
  subnet_id      = aws_subnet.priv_subnet_3.id
  route_table_id = aws_route_table.priv_route_table.id
  depends_on = [
    aws_subnet.priv_subnet_3,
    aws_route_table.priv_route_table
  ]
}

resource "aws_route_table_association" "pub_subnet_1_association" {
  subnet_id      = aws_subnet.pub_subnet_1.id
  route_table_id = aws_route_table.pub_route_table.id
  depends_on = [
    aws_subnet.pub_subnet_1,
    aws_route_table.pub_route_table
  ]
}

resource "aws_route_table_association" "pub_subnet_2_association" {
  subnet_id      = aws_subnet.pub_subnet_2.id
  route_table_id = aws_route_table.pub_route_table.id
  depends_on = [
    aws_subnet.pub_subnet_2,
    aws_route_table.pub_route_table
  ]
}

resource "aws_route_table_association" "pub_subnet_3_association" {
  subnet_id      = aws_subnet.pub_subnet_3.id
  route_table_id = aws_route_table.pub_route_table.id
  depends_on = [
    aws_subnet.pub_subnet_3,
    aws_route_table.pub_route_table
  ]
}

# --- OUTPUTS ---

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.blackjack_vpc.id
}