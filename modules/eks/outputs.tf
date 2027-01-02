# Kubernetes cluster name
output "k8s_cluster_name" {
  value = local.cluster_name
}

# Kubernetes master version
output "k8s_master_version" {
  value = local.k8s_version
}

# Kubeconfig path
output "kubeconfig_path" {
  value = abspath("${path.module}/output/kubeconfig-eks-${var.eks_cluster_index}")
}

# Kubeconfig context
output "kubeconfig_context" {
  value = local.kubeconfig_context
}

output "vpc_id" {
  value       = try(aws_vpc.eks_vpc[0].id, null)
  description = "VPC ID for the EKS cluster"
}

output "private_subnet_ids" {
  value       = try(aws_subnet.eks_private_subnet[*].id, [])
  description = "Private subnet IDs for AgentCore gateway placement"
}

output "public_subnet_ids" {
  value       = try(aws_subnet.eks_public_subnet[*].id, [])
  description = "Public subnet IDs (worker nodes live here unless eks_private_nodes is true)"
}

output "route_table_ids" {
  value = {
    public  = try(aws_route_table.eks_rt[0].id, null)
    private = try(aws_route_table.eks_private_rt[0].id, null)
  }
  description = "Public and private route table IDs (for cross-VPC routing)"
}

output "worker_security_group_id" {
  value       = try(aws_security_group.eks_worker_sec_group[0].id, null)
  description = "Worker node security group ID"
}

output "nat_gateway_public_ip" {
  value       = try(aws_eip.eks_nat_eip[0].public_ip, null)
  description = "Public IP (EIP) of the NAT Gateway used by private-subnet egress traffic"
}

output "aws_load_balancer_controller_role_arn" {
  value       = try(aws_iam_role.aws_load_balancer_controller_role[0].arn, null)
  description = "IRSA role ARN for the AWS Load Balancer Controller service account"
}

output "workload_storage_bucket" {
  value       = try("s3://${aws_s3_bucket.workload_storage[0].bucket}", null)
  description = "Workload storage bucket URI (s3://...), null if not enabled"
}

output "workload_storage_bucket_region" {
  value       = try(aws_s3_bucket.workload_storage[0].region, null)
  description = "AWS region of the workload storage bucket, null if not enabled"
}

output "workload_storage_identity_annotation_key" {
  value       = try(aws_iam_role.workload_storage_role[0].arn, null) != null ? "eks.amazonaws.com/role-arn" : null
  description = "Kubernetes ServiceAccount annotation key for IRSA, null if not enabled"
}

output "workload_storage_identity_annotation_value" {
  value       = try(aws_iam_role.workload_storage_role[0].arn, null)
  description = "IRSA role ARN to annotate the Kubernetes ServiceAccount with, null if not enabled"
}

output "worker_asg_name" {
  value       = try(aws_autoscaling_group.eks_worker_asg[0].name, null)
  description = "Name of the worker node Auto Scaling Group (for scheduled/on-demand node sleep)"
}
