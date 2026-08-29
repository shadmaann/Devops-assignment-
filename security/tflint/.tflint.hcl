# =========================================================================
# TFLint Configuration & Ruleset for Terraform AWS Provider
# =========================================================================

config {
  module = true
  force  = false
}

plugin "aws" {
  enabled = true
  version = "0.26.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

# Enforce explicit instance types and resource declarations
rule "aws_instance_invalid_type" {
  enabled = true
}

rule "aws_db_instance_invalid_type" {
  enabled = true
}
