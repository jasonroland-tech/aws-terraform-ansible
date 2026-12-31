variable "ami" {
  description = "Amazon Linux 2023 AMI ID for us-east-1. LAB-GUIDE.md shows how to look it up."
  type        = string
}

variable "bucket_name" {
  description = "S3 bucket name. Must be unique across all of AWS."
  type        = string
}
