resource "aws_vpclattice_service_network_vpc_association" "main" {
  vpc_identifier             = module.vpc.id
  service_network_identifier = var.service_network_id
}
