variable "ami" {
  description = "Amazon Linux 2023 AMI ID for us-east-1. LAB-GUIDE.md shows how to look it up."
  type        = string
}

variable "my_ip_cidr" {
  description = "Your public IP with /32 on the end. The only outside address allowed to use SSH."
  type        = string

  validation {
    condition     = endswith(var.my_ip_cidr, "/32")
    error_message = "Use one address ending in /32, so SSH is never open to a wider range."
  }
}

variable "key_name" {
  description = "Name of an EC2 key pair that already exists in us-east-1."
  type        = string
  default     = "ansible-lab-key"
}
