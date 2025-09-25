variable "env" {
  type        = string
  description = "Environment name (qa/prod)"
}

variable "region" {
  type        = string
  default     = "us-east-1"
  description = "AWS region"
}

variable "app_name" {
  type        = string
  default     = "acme-app"
  description = "App name prefix"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Common tags"
}

# Imagen/contendor
variable "container_image" {
  type        = string
  default     = "public.ecr.aws/nginx/nginx:latest"
  description = "Container image to deploy"
}

variable "container_port" {
  type        = number
  default     = 80
  description = "Port the container listens on"
}

variable "desired_count" {
  type        = number
  default     = 1
  description = "Number of desired ECS tasks"
}

variable "health_check_path" {
  type        = string
  default     = "/"
  description = "Path for health check"
}

# Base de datos
variable "db_engine_ver" {
  type        = string
  default     = "15.5"
  description = "Database engine version"
}

variable "db_instance_class" {
  type        = string
  default     = "db.t4g.micro"
  description = "Database instance class"
}

variable "db_allocated_gb" {
  type        = number
  default     = 20
  description = "Allocated storage (GB)"
}

variable "db_name" {
  type        = string
  default     = "appdb"
  description = "Database name"
}

variable "db_username" {
  type        = string
  default     = "appuser"
  description = "Database username"
}

variable "db_multi_az" {
  type        = bool
  default     = true
  description = "Enable Multi-AZ deployment"
}

variable "db_backup_days" {
  type        = number
  default     = 7
  description = "Number of backup retention days"
}

variable "alert_emails" {
  description = "Lista de correos que recibirán alertas"
  type        = list(string)
  default     = [] # p.ej: ["tu_correo@dominio.com"]
}

variable "alb_5xx_threshold" {
  type        = number
  default     = 5
}

variable "alb_target_rt_p95_ms" {
  type        = number
  default     = 2000 # 2s
}

variable "ecs_cpu_threshold" {
  type        = number
  default     = 80
}

variable "ecs_mem_threshold" {
  type        = number
  default     = 80
}

variable "rds_cpu_threshold" {
  type        = number
  default     = 80
}

variable "rds_free_storage_bytes" {
  type        = number
  default     = 1073741824 # 1GB
}

variable "rds_connections_threshold" {
  type        = number
  default     = 50
}
