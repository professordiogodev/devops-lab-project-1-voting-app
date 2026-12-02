# Three servers, each sized for what runs on it.

# Done for you: the newest Ubuntu 24.04 image.
data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

# ---------- Example (done): the web-server ----------
resource "aws_instance" "web" {
  ami                    = data.aws_ssm_parameter.ubuntu.value
  instance_type          = "t3.small" # two small web apps (vote, result): why not t3.micro? Be ready to say.
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web.id]
  key_name               = aws_key_pair.ssh.key_name

  # cloud-init installs the packages at first boot (deploy.sh still does the rest)
  user_data = <<-CLOUD
    #cloud-config
    package_update: true
    packages: [python3-venv, nodejs, npm, git, redis-tools, postgresql-client]
  CLOUD

  metadata_options {
    http_tokens   = "required" # IMDSv2 only
    http_endpoint = "enabled"
  }

  tags = { Name = "web-server" } # the checker looks for these exact names
}

# ---------- TODO 5: the worker-server ----------
# Like the web-server, but: in a PRIVATE subnet, with the worker's security group, NO public IP
# (a private subnet does not give one), packages [dotnet-sdk-10.0, git], and tag Name = "worker-server".
# Size: the .NET build is the hungriest step of the project.
# Add depends_on = [aws_nat_gateway.<your NAT>] so the NAT exists before it boots (it needs it to install packages).

# ---------- TODO 6: the data-server ----------
# Private subnet, the data security group, packages [redis-server, postgresql], tag Name = "data-server".
# Size: Redis and PostgreSQL both keep their data in memory. Same depends_on as the worker.
