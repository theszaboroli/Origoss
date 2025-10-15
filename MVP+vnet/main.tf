# Random suffix for unique naming (create this first)
resource "random_integer" "suffix" {
  min = 1000
  max = 9999
}

# Resource Group
resource "azurerm_resource_group" "ghost" {
  name     = "rg-ghost-mvp"
  location = var.location
}

# Virtual Network
resource "azurerm_virtual_network" "ghost" {
  name                = "vnet-ghost"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.ghost.location
  resource_group_name = azurerm_resource_group.ghost.name
}

# Subnet for AKS
resource "azurerm_subnet" "aks" {
  name                 = "subnet-aks"
  resource_group_name  = azurerm_resource_group.ghost.name
  virtual_network_name = azurerm_virtual_network.ghost.name
  address_prefixes     = ["10.0.1.0/24"]
}

# Subnet for MySQL
resource "azurerm_subnet" "mysql" {
  name                 = "subnet-mysql"
  resource_group_name  = azurerm_resource_group.ghost.name
  virtual_network_name = azurerm_virtual_network.ghost.name
  address_prefixes     = ["10.0.2.0/24"]
  
  delegation {
    name = "mysql-delegation"
    service_delegation {
      name = "Microsoft.DBforMySQL/flexibleServers"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action",
      ]
    }
  }
}

# AKS Cluster with VNet integration
resource "azurerm_kubernetes_cluster" "ghost" {
  name                = "aks-ghost-mvp"
  location            = azurerm_resource_group.ghost.location
  resource_group_name = azurerm_resource_group.ghost.name
  dns_prefix          = "ghost-mvp"

  default_node_pool {
    name            = "default"
    node_count      = 1
    vm_size         = "Standard_B2s"
    vnet_subnet_id  = azurerm_subnet.aks.id
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin    = "azure"
    service_cidr      = "10.1.0.0/16"
    dns_service_ip    = "10.1.0.10"
  }

  tags = {
    Environment = "MVP"
  }
}

# Private DNS Zone for MySQL
resource "azurerm_private_dns_zone" "mysql" {
  name                = "privatelink.mysql.database.azure.com"
  resource_group_name = azurerm_resource_group.ghost.name
}

# Link Private DNS Zone to VNet
resource "azurerm_private_dns_zone_virtual_network_link" "mysql" {
  name                  = "mysql-dns-link"
  resource_group_name   = azurerm_resource_group.ghost.name
  private_dns_zone_name = azurerm_private_dns_zone.mysql.name
  virtual_network_id    = azurerm_virtual_network.ghost.id
  registration_enabled  = false
}

# MySQL Flexible Server with private access
resource "azurerm_mysql_flexible_server" "ghost" {
  name                   = "mysql-ghost-${random_integer.suffix.result}"
  resource_group_name    = azurerm_resource_group.ghost.name
  location               = azurerm_resource_group.ghost.location
  administrator_login    = "ghostadmin"
  administrator_password = var.mysql_admin_password
  sku_name               = "B_Standard_B1ms"
  version                = "8.0.21"
  
  backup_retention_days        = 7
  geo_redundant_backup_enabled = false
  
  delegated_subnet_id = azurerm_subnet.mysql.id
  private_dns_zone_id = azurerm_private_dns_zone.mysql.id

  depends_on = [azurerm_private_dns_zone_virtual_network_link.mysql]

  tags = {
    Environment = "MVP"
  }
}

# MySQL Database
resource "azurerm_mysql_flexible_database" "ghost" {
  name                = "ghost_production"
  resource_group_name = azurerm_resource_group.ghost.name
  server_name         = azurerm_mysql_flexible_server.ghost.name
  charset             = "utf8mb4"
  collation           = "utf8mb4_unicode_ci"
}