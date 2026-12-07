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

# 2. Construction de l'image Docker ran-sim:1.0 et chargement dans kind
resource "null_resource" "build_and_load_simulator" {
  depends_on = [kind_cluster.ran_lab]

  triggers = {
    always_run = timestamp()
  }

  provisioner "local-exec" {
    command = "docker build -t ran-sim:1.0 ../simulator && kind load docker-image ran-sim:1.0 --name ${var.cluster_name}"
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

# 6. Déploiement du simulateur Open RAN (Deployment + Service)
resource "kubernetes_deployment" "ran_simulator" {
  depends_on = [null_resource.build_and_load_simulator]

  metadata {
    name      = "ran-simulator"
    namespace = kubernetes_namespace.ran.metadata[0].name
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "ran-simulator"
      }
    }

    template {
      metadata {
        labels = {
          app = "ran-simulator"
        }
      }

      spec {
        container {
          name              = "ran-simulator"
          image             = "ran-sim:1.0"
          image_pull_policy = "IfNotPresent"

          port {
            container_port = 8000
            name           = "metrics"
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "ran_simulator" {
  metadata {
    name      = "ran-simulator"
    namespace = kubernetes_namespace.ran.metadata[0].name
    labels = {
      app = "ran-simulator"
    }
  }

  spec {
    selector = {
      app = "ran-simulator"
    }

    port {
      name        = "metrics"
      port        = 8000
      target_port = 8000
    }
  }
}

# 7. Ressources CRD Prometheus Operator (ServiceMonitor, PrometheusRule, AlertmanagerConfig)
resource "null_resource" "apply_monitoring_manifests" {
  depends_on = [
    helm_release.kps,
    kubernetes_secret.telegram_token,
    kubernetes_service.ran_simulator
  ]

  provisioner "local-exec" {
    command = "kubectl apply -f ../monitoring/ran-alerts.yaml && kubectl apply -f ../monitoring/telegram-config.yaml"
  }
}