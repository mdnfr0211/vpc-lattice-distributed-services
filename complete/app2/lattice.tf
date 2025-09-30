data "aws_iam_policy_document" "gateway_controller" {
  statement {
    sid    = "AllowScopedVPCActions"
    effect = "Allow"
    resources = [
      "*",
    ]
    actions = [
      "ec2:DescribeVpcs",
      "ec2:DescribeSubnets",
      "ec2:DescribeTags",
      "ec2:DescribeSecurityGroups"
    ]
  }
  statement {
    sid    = "AllowScopedLogsActions"
    effect = "Allow"
    resources = [
      "*",
    ]
    actions = [
      "logs:CreateLogDelivery",
      "logs:GetLogDelivery",
      "logs:UpdateLogDelivery",
      "logs:DeleteLogDelivery",
      "logs:ListLogDeliveries"
    ]
  }
  statement {
    sid    = "AllowScopedLatticeActions"
    effect = "Allow"
    resources = [
      "*",
    ]
    actions = [
      "vpc-lattice:*"
    ]
  }
  statement {
    sid    = "AllowScopedIAMActions"
    effect = "Allow"
    resources = [
      "*",
    ]
    actions = [
      "iam:CreateServiceLinkedRole"
    ]
  }
  statement {
    sid    = "AllowScopedTaggingActions"
    effect = "Allow"
    resources = [
      "*",
    ]
    actions = [
      "tag:GetResources"
    ]
  }
}

module "gateway_controller_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role"
  version = "~> 6.0"

  name = local.eks.gateway_controller.role_name

  use_name_prefix = true

  trust_policy_permissions = {
    TrustServiceToAssume = {
      principals = [{
        type = "Service"
        identifiers = [
          "pods.eks.amazonaws.com",
        ]
      }]
      actions = [
        "sts:AssumeRole",
        "sts:TagSession",
      ]
      effect = "Allow"
    }
  }

  policies = {
    custom = module.gateway_controller_policy.arn
  }
}

module "gateway_controller_policy" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-policy"
  version = "~> 6.0"

  policy      = data.aws_iam_policy_document.gateway_controller.json
  name_prefix = local.eks.gateway_controller.policy_name
}

resource "aws_eks_pod_identity_association" "gateway_controller" {
  cluster_name    = module.eks.cluster_name
  namespace       = "gateway-api-controller"
  service_account = "gateway-api-controller"
  role_arn        = module.gateway_controller_role.arn

  depends_on = [
    helm_release.gateway_controller
  ]
}

data "kubectl_file_documents" "gateway_controller_crds" {
  content = file("${path.module}/crds/gateway-controller.yaml")
}

resource "kubectl_manifest" "gateway_controller_crds" {
  for_each = data.kubectl_file_documents.gateway_controller_crds.manifests

  yaml_body = each.value

  depends_on = [
    module.eks
  ]
}

resource "helm_release" "gateway_controller" {
  namespace        = "gateway-api-controller"
  create_namespace = true

  name                = "gateway-api-controller"
  repository          = "oci://public.ecr.aws/aws-application-networking-k8s"
  repository_username = data.aws_ecrpublic_authorization_token.token.user_name
  repository_password = data.aws_ecrpublic_authorization_token.token.password
  chart               = "aws-gateway-controller-chart"
  version             = "v1.1.4"

  set {
    name  = "awsRegion"
    value = data.aws_region.current.region
  }

  set {
    name  = "awsAccountId"
    value = data.aws_caller_identity.current.account_id
  }

  set {
    name  = "clusterVpcId"
    value = module.vpc.id
  }

  set {
    name  = "clusterName"
    value = module.eks.cluster_name
  }

  depends_on = [
    kubectl_manifest.gateway_controller_crds
  ]
}

resource "kubectl_manifest" "gateway_class" {
  yaml_body = <<-YAML
    apiVersion: gateway.networking.k8s.io/v1beta1
    kind: GatewayClass
    metadata:
      name: ${module.eks.cluster_name}
    spec:
      controllerName: application-networking.k8s.aws/gateway-api-controller
  YAML

  depends_on = [
    helm_release.gateway_controller
  ]
}

resource "kubectl_manifest" "gateway" {
  yaml_body = <<-YAML
    apiVersion: gateway.networking.k8s.io/v1beta1
    kind: Gateway
    metadata:
      name: ${var.service_network_name}
    spec:
      gatewayClassName: ${module.eks.cluster_name}
      listeners:
      - name: http
        protocol: HTTP
        port: 80
        allowedRoutes:
          namespaces:
            from: All
  YAML

  depends_on = [
    helm_release.gateway_controller
  ]
}

resource "kubectl_manifest" "route" {
  yaml_body = <<-YAML
    apiVersion: gateway.networking.k8s.io/v1beta1
    kind: HTTPRoute
    metadata:
      name: "${module.eks.cluster_name}-service"
    spec:
      parentRefs:
      - name: ${var.service_network_name}
      rules:
      - backendRefs:
        - name: nginx-service
          namespace: default
          kind: Service
          port: 80
          weight: 100
  YAML

  depends_on = [
    helm_release.gateway_controller
  ]
}
