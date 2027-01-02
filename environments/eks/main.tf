module "defaults" {
  source = "../../modules/defaults"
}

locals {
  dns_enabled      = var.enable_dns
  dns_child_domain = local.dns_enabled ? "${var.dns_child_zone_name}.${var.dns_parent_domain}" : ""

  # Peered VPCs cannot overlap. Without peering every cluster keeps the same block.
  vpc_cidr_blocks = [
    for i in range(var.eks_cluster_count) : cidrsubnet("10.0.0.0/8", 8, var.enable_vpc_peering ? i : 0)
  ]

  vpc_peering_enabled = var.enable_vpc_peering && var.eks_cluster_count > 1

  # One connection per unordered pair, keyed "<lower index>-<higher index>"
  vpc_peering_pairs = local.vpc_peering_enabled ? {
    for pair in setproduct(range(var.eks_cluster_count), range(var.eks_cluster_count)) :
    "${pair[0]}-${pair[1]}" => { requester = pair[0], accepter = pair[1] } if pair[0] < pair[1]
  } : {}
}

# One shared child zone for the entire environment (not per-cluster)
resource "aws_route53_zone" "child" {
  count         = local.dns_enabled ? 1 : 0
  name          = local.dns_child_domain
  force_destroy = true
  tags = {
    "managed-by" = "terraform"
    "created-by" = var.owner
    "team"       = var.team
    "purpose"    = var.purpose
    "provider"   = "eks"
  }
}

resource "aws_route53_record" "child_ns" {
  count   = local.dns_enabled ? 1 : 0
  zone_id = var.dns_parent_zone_id
  name    = local.dns_child_domain
  type    = "NS"
  ttl     = 300
  records = aws_route53_zone.child[0].name_servers
}

module "eks" {
  source = "../../modules/eks"
  count  = var.eks_cluster_count

  enable_eks         = true
  aws_profile        = var.aws_profile
  eks_region         = var.eks_region
  eks_cluster_name   = var.eks_cluster_name
  eks_cluster_index  = count.index + 1
  eks_nodes          = var.eks_nodes
  eks_min_nodes      = var.eks_min_nodes
  eks_max_nodes      = var.eks_max_nodes
  eks_node_type      = var.eks_node_type
  eks_subnets        = var.eks_subnets
  eks_private_nodes  = var.eks_private_nodes
  eks_cidr_block     = local.vpc_cidr_blocks[count.index]
  kubernetes_version = coalesce(var.kubernetes_version, module.defaults.kubernetes_version)

  enable_node_sleep_schedule = var.enable_node_sleep_schedule
  node_sleep_cron            = var.node_sleep_cron
  node_wake_cron             = var.node_wake_cron
  node_sleep_timezone        = var.node_sleep_timezone

  enable_workload_storage        = var.enable_workload_storage
  workload_storage_ksa_namespace = var.workload_storage_ksa_namespace
  workload_storage_ksa_name      = var.workload_storage_ksa_name
  workload_storage_region        = var.workload_storage_region
  workload_storage_force_destroy = var.workload_storage_force_destroy

  owner   = var.owner
  team    = var.team
  purpose = var.purpose

  enable_dns = var.enable_dns
}

# ----------------------------------------------------------------------------------
# VPC peering – private node-to-node connectivity between all clusters
# ----------------------------------------------------------------------------------

resource "aws_vpc_peering_connection" "eks" {
  for_each = local.vpc_peering_pairs

  vpc_id      = module.eks[each.value.requester].vpc_id
  peer_vpc_id = module.eks[each.value.accepter].vpc_id
  auto_accept = true

  tags = {
    Name         = format("%v-%v-%v", var.owner, var.eks_cluster_name, each.key)
    "created-by" = var.owner
    "team"       = var.team
    "purpose"    = var.purpose
    "managed-by" = "terraform"
  }
}

resource "aws_route" "eks_peer" {
  for_each = merge([
    for key, pair in local.vpc_peering_pairs : merge([
      for table in ["public", "private"] : {
        "${pair.requester}-${pair.accepter}-${table}" = { from = pair.requester, to = pair.accepter, table = table, peering = key }
        "${pair.accepter}-${pair.requester}-${table}" = { from = pair.accepter, to = pair.requester, table = table, peering = key }
      }
    ]...)
  ]...)

  route_table_id            = module.eks[each.value.from].route_table_ids[each.value.table]
  destination_cidr_block    = local.vpc_cidr_blocks[each.value.to]
  vpc_peering_connection_id = aws_vpc_peering_connection.eks[each.value.peering].id
}

resource "aws_security_group_rule" "eks_worker_allow_peer_nodeports" {
  count = local.vpc_peering_enabled ? var.eks_cluster_count : 0

  description       = "Allow NodePort traffic from peered cluster VPCs"
  type              = "ingress"
  protocol          = "tcp"
  from_port         = 30000
  to_port           = 32767
  cidr_blocks       = [for i, cidr in local.vpc_cidr_blocks : cidr if i != count.index]
  security_group_id = module.eks[count.index].worker_security_group_id
}

# ----------------------------------------------------------------------------------
# VM workload – attaches to the vm_cluster_index'th cluster's VPC
# ----------------------------------------------------------------------------------

module "vm_workload" {
  source = "../../modules/vm-workload"
  count  = var.enable_vm ? 1 : 0

  enable                           = var.enable_vm
  owner                            = var.owner
  prefix_name                      = var.owner
  vpc_id                           = module.eks[var.vm_cluster_index].vpc_id
  subnet_id                        = module.eks[var.vm_cluster_index].public_subnet_ids[0]
  cluster_worker_security_group_id = module.eks[var.vm_cluster_index].worker_security_group_id
  instance_type                    = var.vm_instance_type

  tags = {
    "owner"      = var.owner
    "managed-by" = "terraform"
  }
}
