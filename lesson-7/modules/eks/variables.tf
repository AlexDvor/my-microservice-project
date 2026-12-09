variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets from Lesson 5 for EKS and the managed nodes."
  type        = list(string)
}

variable "eks_api_public_cidr" {
  description = "IPv4 CIDR allowed to reach the public EKS API."
  type        = string
}
