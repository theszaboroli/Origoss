output "aks_cluster_name" {
  value = azurerm_kubernetes_cluster.ghost.name
}

output "mysql_hostname" {
  value = azurerm_mysql_flexible_server.ghost.fqdn
}

output "mysql_database_name" {
  value = azurerm_mysql_flexible_database.ghost.name
}

output "resource_group_name" {
  value = azurerm_resource_group.ghost.name
}

output "get_credentials_command" {
  value = "az aks get-credentials --resource-group ${azurerm_resource_group.ghost.name} --name ${azurerm_kubernetes_cluster.ghost.name}"
}