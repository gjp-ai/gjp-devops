terraform {
  required_version = ">= 1.10"

  required_providers {
    vultr = {
      source  = "vultr/vultr"
      version = "~> 2.34"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.4"
    }
  }

  # State is kept locally in this folder (terraform.tfstate, gitignored).
  # Back it up: see README.md "State".
}

# The API key is read from the VULTR_API_KEY environment variable; never put it in a file here.
provider "vultr" {
  rate_limit  = 100
  retry_limit = 3
}
