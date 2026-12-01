# DONE FOR YOU: the providers, your handle and the tags. You only edit the backend block (step at the bottom).
terraform {
  required_version = ">= 1.10"
  required_providers {
    aws      = { source = "hashicorp/aws", version = "~> 6.0" }
    tls      = { source = "hashicorp/tls", version = "~> 4.0" }
    local    = { source = "hashicorp/local", version = "~> 2.5" }
    external = { source = "hashicorp/external", version = "~> 2.3" }
  }

  # TODO (Day 1, once the rest works): remote state in S3. The bucket must exist BEFORE Terraform can use it,
  # so create it once by hand (replace <handle> and <account id>; .lab/handle.sh prints your handle and
  # aws sts get-caller-identity --query Account --output text prints the account id):
  #   aws s3api create-bucket --bucket votingapp-tfstate-<handle>-<account id> --region us-east-1
  #   aws s3api put-bucket-versioning --bucket votingapp-tfstate-<handle>-<account id> --versioning-configuration Status=Enabled
  # Then remove the # in front of the 7 lines below, put your bucket name in, and run: terraform init -migrate-state
  # backend "s3" {
  #   bucket       = "votingapp-tfstate-<handle>-<account id>"
  #   key          = "votingapp/terraform.tfstate"
  #   region       = "us-east-1"
  #   use_lockfile = true
  #   encrypt      = true
  # }
}

# Your handle (your IAM user name, shortened). The whole class shares one AWS account.
data "external" "me" {
  program = ["bash", "${path.module}/../.lab/handle.sh", "--json"]
}

locals {
  student = data.external.me.result.student
}

provider "aws" {
  region = var.region
  default_tags {
    tags = { Project = "votingapp", student = local.student } # the checker finds YOUR resources by these two tags
  }
}
