variable "ami" {
  description = "AMI the server starts from."
  type        = string
}

variable "instance_type" {
  description = "Server size, such as t3.micro."
  type        = string
}

variable "name" {
  description = "Name tag shown in the EC2 console."
  type        = string
}
