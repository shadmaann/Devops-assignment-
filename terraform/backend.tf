# =========================================================================
# REMOTE STATE STORAGE & STATE LOCKING
# =========================================================================
# To use this in production:
# 1. Create S3 Bucket: `aws s3api create-bucket --bucket cloudops-terraform-state-prod --region us-east-1`
# 2. Create DynamoDB Table: `aws dynamodb create-table --table-name cloudops-terraform-locks --attribute-definitions AttributeName=LockID,AttributeType=S --key-schema AttributeName=LockID,KeyType=HASH --billing-mode PAY_PER_REQUEST`
# 3. Uncomment this block and run: `terraform init -migrate-state`

/*
terraform {
  backend "s3" {
    bucket         = "cloudops-terraform-state-prod"
    key            = "platform/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "cloudops-terraform-locks"
    encrypt        = true
  }
}
*/
