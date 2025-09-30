module "karpenter_role" {
  source  = "terraform-aws-modules/eks/aws//modules/karpenter"
  version = "~> 21.0"

  cluster_name = module.eks.cluster_name

  create_iam_role = true

  namespace = "karpenter"

  node_iam_role_additional_policies = {
    AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }
}

module "karpenter_node_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 5.0"

  name        = format("%s-%s", "karpenter-node", "sg")
  description = "Managed by Terraform"

  vpc_id = var.vpc_id

  ingress_with_source_security_group_id = [
    {
      from_port                = 0
      to_port                  = 0
      protocol                 = -1
      description              = "EKS Cluster Security Group"
      source_security_group_id = module.eks.cluster_primary_security_group_id
    }
  ]

  ingress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = -1
      description = "VPC Lattice"
      cidr_blocks = "169.254.171.0/24"
    }
  ]

  egress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = -1
      description = "All outbound traffic"
      cidr_blocks = "0.0.0.0/0"
    }
  ]
}
