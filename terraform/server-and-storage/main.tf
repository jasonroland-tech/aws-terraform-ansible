provider "aws" {
  region = "us-east-1"
}

# Storage. New S3 buckets block public access by default.
resource "aws_s3_bucket" "my_bucket" {
  bucket = var.bucket_name

  tags = {
    Name        = "MyS3Bucket"
    Environment = "Dev"
  }
}

# One server, built from the reusable module.
module "my_ec2_instance" {
  source        = "./modules/ec2"
  ami           = var.ami
  instance_type = "t3.micro"
  name          = "Terraform-Module-Instance"
}
