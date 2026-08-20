data "google_client_config" "default" {}

provider "kubernetes" {
  host = "https://${google_container_cluster.taskflow[0].endpoint}"
  cluster_ca_certificate = base64decode(
    google_container_cluster.taskflow[0].master_auth[0].cluster_ca_certificate
  )

  token = data.google_client_config.default.access_token
}

provider "helm" {
  kubernetes = {
    host = "https://${google_container_cluster.taskflow[0].endpoint}"
    cluster_ca_certificate = base64decode(
      google_container_cluster.taskflow[0].master_auth[0].cluster_ca_certificate
    )
    token = data.google_client_config.default.access_token
  }
}

resource "helm_release" "monitoring" {
  count = var.enable_gke ? 1 : 0

  name             = "monitoring"
  namespace        = "monitoring"
  create_namespace = false

  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = "88.2.0"

  values = [
    file("${path.module}/../monitoring/values/kube-prometheus-stack-values.yaml")
  ]

  depends_on = [
    google_container_node_pool.taskflow
  ]

  lifecycle {
    ignore_changes = [
      values,
    ]
  }
}