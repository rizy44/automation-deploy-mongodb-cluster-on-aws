variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "key_name" {
  description = "Name of the SSH key pair"
  type        = string
  default     = "mongodb-key"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "project_tag" {
  description = "Project tag for all resources"
  type        = string
  default     = "mongodb-rs0"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.medium"
}

variable "ubuntu_ami_id" {
  description = "Ubuntu 22.04 AMI ID for the selected region (set from lab or AWS console)"
  type        = string
}

variable "node_count" {
  description = "Number of MongoDB nodes"
  type        = number
  default     = 5
}
