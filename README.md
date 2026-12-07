# Monitoring RAN - Groupe G12 (Personne 2)

## Prerequis
- Cluster Kubernetes (Kind/K3s) + Helm
- kube-prometheus-stack installe (release "kps", namespace "monitoring")

## Ordre de deploiement
1. Stack de monitoring :
   helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
   helm install kps prometheus-community/kube-prometheus-stack -n monitoring --create-namespace
2. Simulateur RAN :
   docker build -t ran-sim:1.0 simulator/
   kind load docker-image ran-sim:1.0 --name ran-lab
   kubectl create namespace ran
   kubectl apply -f k8s/ran-sim.yaml
3. Alertes :
   kubectl apply -f monitoring/ran-alerts.yaml
4. Telegram (le token n'est PAS dans Git) :
   kubectl create secret generic telegram-token -n monitoring --from-literal=token="<TOKEN>"
   kubectl apply -f monitoring/telegram-config.yaml
5. Dashboard : importer dashboards/ran-overview.json dans Grafana

## Demo de panne
kubectl scale deployment ran-simulator -n ran --replicas=0   (panne)
kubectl scale deployment ran-simulator -n ran --replicas=1   (recuperation)
