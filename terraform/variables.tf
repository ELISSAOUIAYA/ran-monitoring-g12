variable "cluster_name" {
  description = "Nom du cluster kind local"
  type        = string
  default     = "ran-lab"
}

variable "telegram_bot_token" {
  description = "Token secret du bot Telegram pour Alertmanager"
  type        = string
  sensitive   = true
}