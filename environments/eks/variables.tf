# ----------------------------------------------------------------------------------
# Common
# ----------------------------------------------------------------------------------

variable "owner" {
  description = "Name of the maintainer of the cluster"
  type        = string

  validation {
    condition     = length(var.owner) > 0
    error_message = "Maintainer of the cluster must be provided."
  }
}

variable "team" {
  description = "Team that maintains the cluster"
  type        = string
  default     = "fe-presale"
}

variable "purpose" {
  description = "Purpose for the cluster"
  type        = string
  default     = "pre-sales"
}

variable "kubernetes_version" {
  description = "Override Kubernetes version (default from modules/defaults)"
  type        = string
  default     = null
}

# ----------------------------------------------------------------------------------
# EKS
# ----------------------------------------------------------------------------------

variable "aws_profile" {
  description = "AWS CLI profile"
  type        = string
  default     = "default"
}

variable "eks_region" {
  description = "AWS region for EKS"
  type        = string
  default     = "ap-southeast-2"
}

variable "eks_cluster_count" {
  description = "Number of EKS clusters"
  type        = number
  default     = 1
}

variable "eks_cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "eks_nodes" {
  description = "EKS Kubernetes worker nodes (desired ASG capacity)"
  type        = number
  default     = 2
}

variable "eks_min_nodes" {
  description = "EKS minimum ASG capacity"
  type        = number
  default     = 1
}

variable "eks_max_nodes" {
  description = "EKS maximum ASG capacity"
  type        = number
  default     = 3
}

variable "eks_node_type" {
  description = "AWS EC2 node instance type"
  type        = string
  default     = "t3.medium"
}

variable "eks_private_nodes" {
  description = "Place worker nodes in private subnets behind the NAT Gateway instead of public subnets"
  type        = bool
  default     = false
}

variable "eks_subnets" {
  description = "Number of subnets"
  type        = number
  default     = 2
}

variable "enable_vpc_peering" {
  description = "Peer the VPCs of all clusters so nodes can reach each other on their private IPs. Gives each cluster its own CIDR block (10.0.0.0/16, 10.1.0.0/16, ...), so toggling it on existing clusters replaces them"
  type        = bool
  default     = false
}

# -- Node sleep schedule

variable "enable_node_sleep_schedule" {
  description = "Scale worker nodes to zero on a recurring schedule to save cost when idle"
  type        = bool
  default     = false
}

variable "node_sleep_cron" {
  description = "Cron expression for when worker nodes scale to zero"
  type        = string
  default     = "30 18 * * MON-FRI"
}

variable "node_wake_cron" {
  description = "Cron expression for when worker nodes scale back up"
  type        = string
  default     = "0 8 * * MON-FRI"
}

variable "node_sleep_timezone" {
  description = "IANA time zone for node_sleep_cron / node_wake_cron"
  type        = string
  default     = "UTC"
}

# -- DNS

variable "enable_dns" {
  description = "Enable Route53 child zone and worker node Route53 IAM policy"
  type        = bool
  default     = false
}

variable "enable_workload_storage" {
  description = "Create an S3 bucket + IRSA role, bound to a given Kubernetes ServiceAccount -- generic object storage for whatever workload needs it"
  type        = bool
  default     = false
}

variable "workload_storage_ksa_namespace" {
  description = "Namespace of the Kubernetes ServiceAccount to bind the storage IRSA role to"
  type        = string
  default     = ""
}

variable "workload_storage_ksa_name" {
  description = "Names of the Kubernetes ServiceAccounts to bind the storage IRSA role to"
  type        = list(string)
  default     = []
}

variable "workload_storage_region" {
  description = "AWS region of the workload storage bucket, for clients that do not know the cluster's region yet (Default: the cluster's region)"
  type        = string
  default     = null
}

variable "workload_storage_force_destroy" {
  description = "Allow Terraform to delete the workload storage bucket even if it still contains objects"
  type        = bool
  default     = false
}

variable "dns_parent_zone_id" {
  description = "Route53 parent hosted zone ID"
  type        = string
  default     = null
}

variable "dns_parent_domain" {
  description = "Parent domain (e.g., kasunt.apac.fe.solo.io)"
  type        = string
  default     = null
}

variable "dns_child_zone_name" {
  description = "Child zone subdomain (e.g., demo)"
  type        = string
  default     = null
}

# ----------------------------------------------------------------------------------
# VM workload
# ----------------------------------------------------------------------------------

variable "enable_vm" {
  description = "Enable VM workload instance (attached to one cluster's VPC)"
  type        = bool
  default     = false
}

variable "vm_cluster_index" {
  description = "Index into the EKS cluster list that the VM workload attaches to (0-based, default: 0 = first cluster)"
  type        = number
  default     = 0
}

variable "vm_instance_type" {
  description = "EC2 instance type for the VM workload"
  type        = string
  default     = "t3.micro"
}
