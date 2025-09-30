locals {
  ecs = {
    cluster_name        = "vpc-lattice-demo-cluster"
    service_name        = "vpc-lattice-demo-service-1"
    container_name      = "demo-app"
    container_port      = 80
    container_port_name = "nginx"
    tg_name             = "vpc-lattice-demo-tg"
  }

  vpc = {
    name = "vpc-lattice-demo"
  }
}
