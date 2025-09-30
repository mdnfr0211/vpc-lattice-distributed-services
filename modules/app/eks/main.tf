data "aws_caller_identity" "current" {}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = var.eks_name
  kubernetes_version = var.eks_version

  endpoint_public_access = var.endpoint_public_access

  addons = {
    coredns = {
      most_recent = true
    }
    kube-proxy = {
      most_recent = true
    }
    vpc-cni = {
      most_recent    = true
      before_compute = true
    }
    aws-ebs-csi-driver = {
      most_recent = true
    }
    eks-pod-identity-agent = {
      most_recent = true
    }
  }

  vpc_id                   = var.vpc_id
  subnet_ids               = var.subnet_ids
  control_plane_subnet_ids = var.control_plane_subnet_ids

  create_security_group      = true
  create_node_security_group = false

  eks_managed_node_groups = {
    default = {
      use_custom_launch_template = false

      min_size       = 1
      max_size       = 2
      desired_size   = 2
      instance_types = ["t3.small"]
      disk_size      = 50
    }
  }

  authentication_mode = "API_AND_CONFIG_MAP"
  access_entries = {
    1 = {
      kubernetes_groups = []
      principal_arn     = data.aws_caller_identity.current.arn
      policy_associations = {
        1 = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  tags = var.tags
}

resource "aws_security_group_rule" "eks_allow_karpenter" { # To Avoid Circular Depedendency with Karpenter Node SG Module
  type                     = "ingress"
  to_port                  = 0
  protocol                 = "-1"
  source_security_group_id = module.karpenter_node_sg.security_group_id
  from_port                = 0
  security_group_id        = module.eks.cluster_security_group_id
}
