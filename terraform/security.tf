# One security group per machine. Each one trusts only the machines that really call it.
# THIS IS WHERE THE MARKS ARE: the web group is done as an example, the other two are yours.

# ---------- Example (done): the web-server's group ----------
resource "aws_security_group" "web" {
  name        = "votingapp-web"
  description = "web-server: vote on 80 and result on 8080 for everyone, SSH from my IP"
  vpc_id      = aws_vpc.main.id
  tags        = { Name = "sg-web" }
}

resource "aws_vpc_security_group_ingress_rule" "web_vote" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0" # everyone
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "web_result" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 8080
  to_port           = 8080
}

resource "aws_vpc_security_group_ingress_rule" "web_ssh" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = var.my_ip_cidr # only you
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "web_out" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0" # the server may call out anywhere (packages, Redis, PostgreSQL)
  ip_protocol       = "-1"
}

# ---------- TODO 3: the worker-server's group ----------
# Accepts ONLY SSH, and only from the web-server's group (the jump host). It may call out anywhere.
# A rule that trusts another group uses   referenced_security_group_id = aws_security_group.web.id
# instead of cidr_ipv4.

# ---------- TODO 4: the data-server's group ----------
# Accepts 6379 (Redis) and 5432 (PostgreSQL) only from the groups that need them, and SSH only from the
# jump host. Which machines call Redis? Which call PostgreSQL? (Follow one vote in the brief's diagram.)
# Never a CIDR here: group references only.
