# DONE FOR YOU: one key pair for the three servers. Terraform creates it and writes the private key to
# ../votingapp.pem (never commit it: .gitignore already excludes *.pem).
# SSH:  ssh -i votingapp.pem ubuntu@<web public IP>
#       ssh -i votingapp.pem -J ubuntu@<web public IP> ubuntu@<private IP>      (-J = through the jump host)
resource "tls_private_key" "ssh" {
  algorithm = "ED25519"
}

resource "aws_key_pair" "ssh" {
  key_name   = "votingapp-${local.student}"
  public_key = tls_private_key.ssh.public_key_openssh
}

resource "local_sensitive_file" "private_key" {
  content         = tls_private_key.ssh.private_key_openssh
  filename        = "${path.module}/../votingapp.pem"
  file_permission = "0600"
}
