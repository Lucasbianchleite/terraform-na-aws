resource "aws_vpc" "minecraft" {
  cidr_block           = "10.47.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = var.project_name }
}

resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.minecraft.id
  cidr_block = "10.47.10.0/24"

  tags = { Name = "${var.project_name}-public" }
}

resource "aws_internet_gateway" "minecraft" {
  vpc_id = aws_vpc.minecraft.id

  tags = { Name = var.project_name }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.minecraft.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.minecraft.id
  }

  tags = { Name = "${var.project_name}-public" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "minecraft" {
  name        = var.project_name
  description = "Minecraft Java e HTTPS de saida"
  vpc_id      = aws_vpc.minecraft.id

  tags = { Name = var.project_name }
}

resource "aws_vpc_security_group_ingress_rule" "player" {
  for_each = var.player_cidrs

  security_group_id = aws_security_group.minecraft.id
  description       = "Minecraft Java"
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 25565
  to_port           = 25565
}

resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.minecraft.id
  description       = "Pacotes, autenticacao do jogo, SSM e S3"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_eip" "minecraft" {
  domain = "vpc"

  tags = { Name = var.project_name }
}

resource "aws_eip_association" "minecraft" {
  instance_id   = aws_instance.minecraft.id
  allocation_id = aws_eip.minecraft.id

  depends_on = [aws_route_table_association.public]
}
