variable "vpc_cidr_block" {
  description = "IPv4 CIDR block for the VPC."
  type        = string
}

variable "public_subnets" {
  description = "Public subnet CIDRs in the same order as availability_zones."
  type        = list(string)
}

variable "private_subnets" {
  description = "Private subnet CIDRs in the same order as availability_zones."
  type        = list(string)
}

variable "availability_zones" {
  description = "Availability zones for the public and private subnet pairs."
  type        = list(string)
}

variable "vpc_name" {
  description = "Name used to tag the VPC and its resources."
  type        = string
}
