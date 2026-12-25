variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets in the final project VPC for EKS and the managed nodes."
  type        = list(string)
}

variable "eks_api_public_cidr" {
  description = "IPv4 CIDR allowed to reach the public EKS API."
  type        = string
}

variable "kubernetes_version" {
  description = "EKS Kubernetes minor version."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for the managed worker nodes."
  type        = string
}
