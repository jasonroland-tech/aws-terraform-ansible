provider "aws" {
  region = "us-east-1"
}

# SSH only: from one address, and between servers that share this group.
resource "aws_security_group" "lab" {
  name = "ansible-lab-sg"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
    self        = true
  }

  # Outbound is open so the servers can download packages.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "web1" {
  ami                    = var.ami
  instance_type          = "t3.micro"
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.lab.id]

  tags = {
    Name = "WebServer1"
  }
}

resource "aws_instance" "web2" {
  ami                    = var.ami
  instance_type          = "t3.micro"
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.lab.id]

  tags = {
    Name = "WebServer2"
  }
}

resource "aws_instance" "web3" {
  ami                    = var.ami
  instance_type          = "t3.micro"
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.lab.id]

  tags = {
    Name = "WebServer3"
  }
}
