## Prerequis
- Docker Desktop, kind, kubectl, helm, terraform

## Deploiement automatise (une commande)
1. Creer terraform/terraform.tfvars (non versionne) :
   telegram_bot_token = "<TOKEN>"
2. cd terraform
   terraform init
   terraform apply
3. Acces Grafana : kubectl port-forward -n monitoring svc/kps-grafana 3000:80
4. Importer dashboards/ran-overview.json dans Grafana

## Image du simulateur
ran-sim:2.0 (build et chargement dans kind faits par Terraform)

## Demo de panne
Congestion :
  kubectl set env deployment/o-du-cell-1 FORCE_LOAD=1.0 -n ran
  kubectl set env deployment/o-cu-cell-1 FORCE_LOAD=1.0 -n ran
  (retour : FORCE_LOAD- au lieu de FORCE_LOAD=1.0)
Panne :
  kubectl scale deployment o-du-cell-2 -n ran --replicas=0
  (recuperation : --replicas=1)