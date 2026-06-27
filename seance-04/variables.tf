variable "minio_root_user" {
  description = "Utilisateur root MinIO"
  type        = string
  default     = "anfa-admin"
}

variable "minio_root_password" {
  description = "Mot de passe root MinIO"
  type        = string
  sensitive   = true
}

variable "minio_api_port" {
  description = "Port externe pour l'API MinIO"
  type        = number
  default     = 9010
}

variable "minio_console_port" {
  description = "Port externe pour la console MinIO"
  type        = number
  default     = 9011
}

variable "container_name" {
  description = "Nom du conteneur Docker"
  type        = string
  default     = "anfa-minio-tf"
}
