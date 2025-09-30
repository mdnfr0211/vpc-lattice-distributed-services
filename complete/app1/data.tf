data "aws_region" "current" {}

data "aws_availability_zones" "available" {}

data "aws_ec2_managed_prefix_list" "lattice" {
  name = "com.amazonaws.${data.aws_region.current.region}.vpc-lattice"
}
