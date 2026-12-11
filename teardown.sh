#!/usr/bin/env bash
# Destroys what your Terraform created. Run with: ./teardown.sh
set -u
cd "$(dirname "$0")/terraform" 2>/dev/null || { echo "No terraform/ directory." >&2; exit 1; }
# my_ip_cidr has no default (on purpose), and destroy does not need your real address, so any valid value will do:
# this way the script works even if you passed your IP with -var and never wrote a terraform.tfvars file.
terraform destroy -auto-approve -var "my_ip_cidr=${MY_IP_CIDR:-203.0.113.1/32}"
echo "Now delete your state bucket (empty it first, including all versions), votingapp.pem and .secrets/, then run ./verify-teardown.sh"
