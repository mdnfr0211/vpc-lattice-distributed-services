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

  enable_volume_tags = false
  root_block_device = {
    encrypted  = true
    type       = "gp3"
    throughput = 200
    size       = 20
  }

  create_security_group = true

  security_group_egress_rules = {
    "all" = {
      cidr_ipv4   = "0.0.0.0/0"
      description = "Allow all outbound traffic"
      from_port   = -1
      ip_protocol = "-1"
    }
  }
}
