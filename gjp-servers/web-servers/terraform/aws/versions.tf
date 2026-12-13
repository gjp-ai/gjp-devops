terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.4"
    }
  }

  # Remote state in S3 (bucket created by bootstrap/).
  # bucket/region/profile come from backend.hcl: see scripts/init.sh.
  backend "s3" {
    key          = "web-servers/aws/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
