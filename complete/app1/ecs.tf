
module "ecs_cluster" {
  source  = "terraform-aws-modules/ecs/aws//modules/cluster"
  version = "~> 6.0"

  name = local.ecs.cluster_name

  cloudwatch_log_group_retention_in_days = 7
  configuration = {
    execute_command_configuration = {
      logging = "OVERRIDE"
      log_configuration = {
        cloud_watch_log_group_name = "/aws/ecs/${local.ecs.cluster_name}"
      }
    }
  }
}

module "ecs_service" {
  source  = "terraform-aws-modules/ecs/aws//modules/service"
  version = "~> 6.0"

  name        = local.ecs.service_name
  cluster_arn = module.ecs_cluster.arn


  container_definitions = {
    nginx = {
      cpu       = 256
      memory    = 512
      essential = true
      image     = "nginx:latest"
      portMappings = [
        {
          name          = local.ecs.container_port_name
          containerPort = 80
          hostPort      = 80
          protocol      = "tcp"
          appProtocol   = "http"
        }
      ]
      readonlyRootFilesystem = false
    }
  }

  create_infrastructure_iam_role = false
  infrastructure_iam_role_arn    = module.iam_role.arn

  vpc_lattice_configurations = {
    role_arn         = ""
    target_group_arn = aws_vpclattice_target_group.main.arn
    port_name        = local.ecs.container_port_name
  }

  subnet_ids = module.vpc.private_subnet_ids
  security_group_ingress_rules = {
    lattice = {
      description    = "VPC Lattice"
      from_port      = local.ecs.container_port
      ip_protocol    = "tcp"
      prefix_list_id = data.aws_ec2_managed_prefix_list.lattice.id
    }
  }
  security_group_egress_rules = {
    all = {
      ip_protocol = "-1"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
}

module "iam_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role"
  version = "~> 6.0"

  name = local.ecs.service_name

  use_name_prefix = true

  trust_policy_permissions = {
    TrustServiceToAssume = {
      principals = [{
        type = "Service"
        identifiers = [
          "ecs.amazonaws.com",
        ]
      }]
      actions = ["sts:AssumeRole"]
      effect  = "Allow"
    }
  }

  policies = {
    AmazonECSInfrastructureRolePolicyForVpcLattice = "arn:aws:iam::aws:policy/AmazonECSInfrastructureRolePolicyForVpcLattice"
  }
}
