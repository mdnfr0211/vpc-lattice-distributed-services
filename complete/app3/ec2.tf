data "template_file" "nginx" {
  template = file("${path.module}/nginx.sh")
}

module "ec2" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 6.0"

  name = local.ec2.name

  ami               = data.aws_ami.ubuntu.id
  instance_type     = "t3.micro"
  availability_zone = data.aws_availability_zones.available.names[0]
  subnet_id         = module.vpc.private_subnet_ids[0]

  associate_public_ip_address = false

  create_iam_instance_profile = true
  iam_role_policies = {
    "AmazonSSMManagedInstanceCore" = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }

  user_data = data.template_file.nginx.rendered

  enable_volume_tags = false
  root_block_device = {
    encrypted  = true
    type       = "gp3"
    throughput = 200
    size       = 20
  }

  create_security_group = true

  security_group_ingress_rules = {
    lattice = {
      prefix_list_id = data.aws_ec2_managed_prefix_list.lattice.id
      description    = "VPC Lattice"
      from_port      = 80
      to_port        = 80
      ip_protocol    = "tcp"
    }
  }

  security_group_egress_rules = {
    "all" = {
      cidr_ipv4   = "0.0.0.0/0"
      description = "Allow all outbound traffic"
      from_port   = -1
      ip_protocol = "-1"
    }
  }
}
