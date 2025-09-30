module "eks" {
  source = "../../modules/app/eks"

  eks_name                 = local.eks.name
  eks_version              = local.eks.version
  vpc_id                   = module.vpc.id
  subnet_ids               = module.vpc.private_subnet_ids
  control_plane_subnet_ids = module.vpc.private_subnet_ids
}
