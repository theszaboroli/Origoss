# Resource Group
resource "azurerm_resource_group" "ghost" {
  name     = "rg-ghost-mvp"
  location = var.location
}

# AKS Cluster (Simplified - without VNet integration)
resource "azurerm_kubernetes_cluster" "ghost" {
  name                = "aks-ghost-mvp"
  location            = azurerm_resource_group.ghost.location
  resource_group_name = azurerm_resource_group.ghost.name
  dns_prefix          = "ghost-mvp"

  default_node_pool {
    name       = "default"
    node_count = 1
    vm_size    = "Standard_B2s"
  }

  identity {
    type = "SystemAssigned"
  }

  tags = {
    Environment = "MVP"
  }
}

# MySQL Flexible Server (Public access for MVP simplicity)
resource "azurerm_mysql_flexible_server" "ghost" {
  name                   = "mysql-ghost-${random_integer.suffix.result}"
  resource_group_name    = azurerm_resource_group.ghost.name
  location               = azurerm_resource_group.ghost.location
  administrator_login    = "ghostadmin"
  administrator_password = var.mysql_admin_password
  sku_name               = "B_Standard_B1ms"
  version                = "8.0.21"
  
  backup_retention_days  = 7
  geo_redundant_backup_enabled = false

  tags = {
    Environment = "MVP"
  }
}

# Firewall rule to allow AKS to connect to MySQL
resource "azurerm_mysql_flexible_server_firewall_rule" "aks_to_mysql" {
  name                = "AllowAKS"
  resource_group_name = azurerm_resource_group.ghost.name
  server_name         = azurerm_mysql_flexible_server.ghost.name
  start_ip_address    = "0.0.0.0"
  end_ip_address      = "255.255.255.255"
}

# MySQL Database
resource "azurerm_mysql_flexible_database" "ghost" {
  name                = "ghost_production"
  resource_group_name = azurerm_resource_group.ghost.name
  server_name         = azurerm_mysql_flexible_server.ghost.name
  charset             = "utf8mb4"
  collation           = "utf8mb4_unicode_ci"
}

# Random suffix for unique naming
resource "random_integer" "suffix" {
  min = 1000
  max = 9999
}