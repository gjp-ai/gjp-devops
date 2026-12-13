provider "aws" {
  profile = var.profile
  region  = var.region

  default_tags {
    tags = {
      Product     = var.product_name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
