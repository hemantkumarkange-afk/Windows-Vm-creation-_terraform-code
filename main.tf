terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.62.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "4a2bd9b8-93e3-48fb-bd47-e4ee7c7774e9"
}

# Resource Group
resource "azurerm_resource_group" "MyRG" {
  name     = "MyRG"
  location = "southeastasia"
}

# Virtual Network
resource "azurerm_virtual_network" "MyVnet" {
  name                = "MyVnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.MyRG.location
  resource_group_name = azurerm_resource_group.MyRG.name
}

# Subnet
resource "azurerm_subnet" "MySubnet" {
  name                 = "MySubnet"
  resource_group_name  = azurerm_resource_group.MyRG.name
  virtual_network_name = azurerm_virtual_network.MyVnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# Public IP (Standard must be Static)
resource "azurerm_public_ip" "MyPublicIP" {
  name                = "MyPublicIP"
  location            = azurerm_resource_group.MyRG.location
  resource_group_name = azurerm_resource_group.MyRG.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# Network Security Group
resource "azurerm_network_security_group" "MyNSG" {
  name                = "MyNSG"
  location            = azurerm_resource_group.MyRG.location
  resource_group_name = azurerm_resource_group.MyRG.name

  # RDP
  security_rule {
    name                       = "Allow-RDP"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # SSH
  security_rule {
    name                       = "Allow-SSH"
    priority                   = 1010
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # HTTP
  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 1020
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # HTTPS
  security_rule {
    name                       = "Allow-HTTPS"
    priority                   = 1030
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}
# Network Interface
resource "azurerm_network_interface" "MyNIC" {
  name                = "MyNIC"
  location            = azurerm_resource_group.MyRG.location
  resource_group_name = azurerm_resource_group.MyRG.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.MySubnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.MyPublicIP.id
  }
}

# Associate NSG to NIC
resource "azurerm_network_interface_security_group_association" "MyAssoc" {
  network_interface_id      = azurerm_network_interface.MyNIC.id
  network_security_group_id = azurerm_network_security_group.MyNSG.id
}
# Windows Virtual Machine
resource "azurerm_windows_virtual_machine" "MyVM" {
  name                = "MyWindowsVM"
  resource_group_name = azurerm_resource_group.MyRG.name
  location            = azurerm_resource_group.MyRG.location
  size                = "Standard_D2as_v4"
  admin_username      = "Hkadmin"
  admin_password      = "Orange@12345"

  network_interface_ids = [
    azurerm_network_interface.MyNIC.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-Datacenter"
    version   = "latest"
  }
}