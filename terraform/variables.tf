# DONE FOR YOU. Add your own variables here if you need more.
variable "region" {
  description = "AWS region. The checker reads it from here, so set it only here."
  type        = string
  default     = "us-east-1"
}

variable "my_ip_cidr" {
  description = "Your public IP as a /32 (curl -s https://checkip.amazonaws.com, then add /32). The only address allowed to SSH in."
  type        = string
  # No default on purpose: Terraform asks for it, or you pass it: terraform apply -var "my_ip_cidr=1.2.3.4/32"
}
