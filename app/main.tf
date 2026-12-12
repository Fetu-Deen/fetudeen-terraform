data "aws_route53_zone" "main" {
  name = "fetudeen.com"
}
# output "zone_id" {
#   value = data.aws_route53_zone.main.zone_id
# }
data "aws_vpc" "default" {
  default = true
}
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}
# output "ami_info" {
#   value = "${data.aws_ami.al2023.id} - ${data.aws_ami.al2023.name}"
# }
resource "aws_security_group" "web" {
  name        = "fetudeen-web-sg"
  description = "Web server - HTTP from anywhere, SSH from my IP"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Name = "fetudeen-web-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.web.id
  description       = "HTTP from anywhere"

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 80
  ip_protocol = "tcp"
  to_port     = 80
}
resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.web.id
  description       = "ssh from my ip"
  cidr_ipv4         = var.my_ip
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.web.id
  description       = "All outbound traffic"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" //allows all protocol:TCP, UDP, ICMP, everything
}

resource "aws_key_pair" "main" {
  key_name   = "fetu-mac"
  public_key = file("~/.ssh/id_ed25519.pub")
}

resource "aws_instance" "web" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.micro"
  key_name                    = aws_key_pair.main.key_name
  vpc_security_group_ids      = [aws_security_group.web.id]
  user_data                   = file("${path.module}/user_data.sh")
  user_data_replace_on_change = true

  tags = {
    Name = "fetudeen-web"
  }
}



resource "aws_eip" "web" {
  instance = aws_instance.web.id
  domain   = "vpc"
  tags     = { Name = "fetudeen-web-eip" }
}
output "public_ip" {
  value = aws_eip.web.public_ip
}

resource "aws_route53_record" "apex" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = data.aws_route53_zone.main.name
  type    = "A"
  ttl     = 300
  records = [aws_eip.web.public_ip]
}
