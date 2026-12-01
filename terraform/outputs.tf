# ---------- Example (done): the two public URLs ----------
output "vote_url" {
  description = "The vote page"
  value       = "http://${aws_instance.web.public_ip}/"
}

output "result_url" {
  description = "The result page"
  value       = "http://${aws_instance.web.public_ip}:8080/"
}

output "web_public_ip" {
  description = "The jump host"
  value       = aws_instance.web.public_ip
}

# ---------- TODO 7: the private IPs ----------
# Two outputs, with exactly these names (deploy.sh reads them):
#   worker_private_ip = the private_ip of your worker-server
#   data_private_ip   = the private_ip of your data-server
