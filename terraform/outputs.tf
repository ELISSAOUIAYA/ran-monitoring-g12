output "cluster_name" {
  description = "Nom du cluster Kubernetes provisionné"
  value       = kind_cluster.ran_lab.name
}

output "grafana_port_forward_cmd" {
  description = "Commande pour accéder à Grafana en local"
  value       = "kubectl port-forward -n monitoring svc/kps-grafana 3000:80"
}