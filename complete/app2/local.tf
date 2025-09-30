locals {
  eks = {
    name    = "demo-eks-cluster"
    version = "1.33"

    gateway_controller = {
      role_name   = "demo-iam-role-eks-gateway-controller"
      policy_name = "demo-iam-policy-eks-gateway-controller"
    }
  }
  vpc = {
    name = "vpc-lattice-demo"
  }
}
