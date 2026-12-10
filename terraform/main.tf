# 1. Création du cluster Kubernetes local via kind
resource "kind_cluster" "ran_lab" {
  name           = var.cluster_name
  wait_for_ready = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"
    }
  }
}

# Configuration des providers Kubernetes et Helm liés au cluster créé
provider "kubernetes" {
  host                   = kind_cluster.ran_lab.endpoint
  client_certificate     = kind_cluster.ran_lab.client_certificate
  client_key             = kind_cluster.ran_lab.client_key
  cluster_ca_certificate = kind_cluster.ran_lab.cluster_ca_certificate
  config_path            = null
}

provider "helm" {
  kubernetes {
    host                   = kind_cluster.ran_lab.endpoint
    client_certificate     = kind_cluster.ran_lab.client_certificate
    client_key             = kind_cluster.ran_lab.client_key
    cluster_ca_certificate = kind_cluster.ran_lab.cluster_ca_certificate
    config_path            = null
  }
}

# 2. Construction de l'image Docker ran-sim:2.0 et chargement dans kind
resource "null_resource" "build_and_load_simulator" {
  depends_on = [kind_cluster.ran_lab]

  triggers = {
    always_run = timestamp()
  }

  provisioner "local-exec" {
    command = "docker build -t ran-sim:2.0 ../simulator && kind load docker-image ran-sim:2.0 --name ${var.cluster_name}"
  }
}

# 3. Création des namespaces monitoring et ran
resource "kubernetes_namespace" "monitoring" {
  depends_on = [kind_cluster.ran_lab]
  metadata {
    name = "monitoring"
  }
}

resource "kubernetes_namespace" "ran" {
  depends_on = [kind_cluster.ran_lab]
  metadata {
    name = "ran"
  }
}

# 4. Déploiement de kube-prometheus-stack (Prometheus, Grafana, Alertmanager)
resource "helm_release" "kps" {
  name       = "kps"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  namespace  = kubernetes_namespace.monitoring.metadata[0].name
  wait       = true
  timeout    = 900
}

# 5. Secret Telegram pour Alertmanager
resource "kubernetes_secret" "telegram_token" {
  metadata {
    name      = "telegram-token"
    namespace = kubernetes_namespace.monitoring.metadata[0].name
  }

  data = {
    token = var.telegram_bot_token
  }

  type = "Opaque"
}

# 6. Simulateur O-RAN (6 pods : O-RU/O-DU/O-CU x 2 cellules) + PodMonitor,
#    puis PrometheusRule et AlertmanagerConfig (CRDs du Prometheus Operator)
resource "null_resource" "apply_monitoring_manifests" {
  depends_on = [
    helm_release.kps,
    kubernetes_secret.telegram_token,
    kubernetes_namespace.ran,
    null_resource.build_and_load_simulator
  ]

  provisioner "local-exec" {
    command = "kubectl apply -f ../k8s/ran-sim.yaml && kubectl apply -f ../monitoring/ran-alerts.yaml && kubectl apply -f ../monitoring/telegram-config.yaml"
  }
}
