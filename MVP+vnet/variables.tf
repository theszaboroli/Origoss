variable "location" {
  description = "Azure region"
  type        = string
  default     = "western-europe"
}

variable "mysql_admin_password" {
  description = "MySQL admin password"
  type        = string
  sensitive   = true
}