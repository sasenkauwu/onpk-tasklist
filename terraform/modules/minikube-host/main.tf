# Najnovsi Amazon Linux 2023
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# Zisti velkost pamate, aby minikube dostal tri stvrtiny.
data "aws_ec2_instance_type" "this" {
  instance_type = var.instance_type
}

resource "aws_key_pair" "this" {
  key_name   = var.name
  public_key = var.public_key
}

# Firewall: dnu iba SSH a aplikacia, oboje iba z jednej adresy.
resource "aws_security_group" "this" {
  name        = var.name
  description = "SSH and TaskList access from admin address only"
  vpc_id      = var.vpc_id

  tags = { Name = var.name }
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.this.id
  description       = "SSH"
  cidr_ipv4         = var.admin_cidr
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "app" {
  security_group_id = aws_security_group.this.id
  description       = "TaskList NodePort"
  cidr_ipv4         = var.admin_cidr
  ip_protocol       = "tcp"
  from_port         = var.app_port
  to_port           = var.app_port
}

# Von moze vsetko, server si stahuje nastroje a images.
resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  description       = "Outbound"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_instance" "this" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.this.id]
  key_name                    = aws_key_pair.this.key_name
  associate_public_ip_address = true

  # Skript pri prvom starte nainstaluje nastroje a nasadi aplikaciu.
  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    app_port        = var.app_port
    app_version     = var.app_version
    repo_url        = var.repo_url
    minikube_memory = floor(data.aws_ec2_instance_type.this.memory_size * 0.75)
  })
  # Zmena skriptu alebo verzie vytvori cisty novy server.
  user_data_replace_on_change = true

  root_block_device {
    volume_type = "gp3"
    volume_size = 30
    encrypted   = true
  }

  # Udaje o serveri su dostupne iba s tokenom (IMDSv2).
  metadata_options {
    http_tokens = "required"
  }

  tags = { Name = var.name }

  # Novsia verzia Amazon Linuxu nema sama od seba zmazat beziaci server.
  lifecycle {
    ignore_changes = [ami]
  }
}
