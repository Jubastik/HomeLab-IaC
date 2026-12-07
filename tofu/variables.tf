variable "proxmox_endpoint" {
  description = "API endpoint хоста Proxmox через VPN"
  type        = string
  default     = "https://10.10.8.2:8006/"
}

variable "proxmox_node_name" {
  description = "Имя узла Proxmox"
  type        = string
  default     = "pve1"
}

variable "proxmox_ssh_user" {
  description = "SSH-пользователь Proxmox для загрузки snippets"
  type        = string
  default     = "root"
}

variable "proxmox_ssh_address" {
  description = "Явный IP-адрес Proxmox для SSH-загрузки snippets через VPN"
  type        = string
  default     = "10.10.8.2"
}

variable "proxmox_tls_insecure" {
  description = "Разрешить самоподписанный TLS-сертификат Proxmox API"
  type        = bool
  default     = true
}

variable "vm_datastore_id" {
  description = "Хранилище LVM-thin для дисков ВМ на Proxmox"
  type        = string
  default     = "local-lvm"
}

variable "iso_datastore_id" {
  description = "Локальное хранилище для cloud-init snippets и импорта образов"
  type        = string
  default     = "local"
}

variable "sdn_vnet" {
  description = "Имя SDN VNet для подключения ВМ"
  type        = string
  default     = "vnet0"
}

variable "sdn_gateway" {
  description = "Шлюз подсети vnet0"
  type        = string
  default     = "10.173.1.1"
}

variable "vm_dns_servers" {
  description = "DNS-серверы для ВМ"
  type        = list(string)
  default     = ["1.1.1.1", "9.9.9.9"]
}

variable "vm_ssh_user" {
  description = "Имя пользователя внутри ВМ для cloud-init"
  type        = string
  default     = "artem"
}

variable "vm_ssh_public_key" {
  description = "Публичный SSH-ключ администратора для ВМ"
  type        = string
}

variable "debian_cloud_image_url" {
  description = "URL официального образа Debian 13 Trixie genericcloud"
  type        = string
  default     = "https://cloud.debian.org/images/cloud/trixie/latest/debian-13-genericcloud-amd64.qcow2"
}

variable "vms" {
  description = "Описание ВМ на pve1; при 0 < memory_floating <= memory_dedicated включается Ballooning"
  type = map(object({
    enabled          = optional(bool, true)
    vm_id            = number
    cores            = number
    memory_dedicated = number
    memory_floating  = number
    disk_size        = number
    ip_cidr          = string
    ansible_group    = string
    tags             = optional(list(string), [])
  }))
  default = {
    docker-01 = {
      enabled          = true
      vm_id            = 101
      cores            = 4
      memory_dedicated = 6144
      memory_floating  = 2048
      disk_size        = 40
      ip_cidr          = "10.173.1.10/24"
      ansible_group    = "docker_hosts"
      tags             = ["docker"]
    }
    k3s-cp-01 = {
      enabled          = false
      vm_id            = 111
      cores            = 2
      memory_dedicated = 3072
      memory_floating  = 1024
      disk_size        = 20
      ip_cidr          = "10.173.1.20/24"
      ansible_group    = "k3s_nodes"
      tags             = ["k3s", "control-plane"]
    }
    k3s-worker-01 = {
      enabled          = false
      vm_id            = 112
      cores            = 2
      memory_dedicated = 4096
      memory_floating  = 1024
      disk_size        = 20
      ip_cidr          = "10.173.1.21/24"
      ansible_group    = "k3s_nodes"
      tags             = ["k3s", "worker"]
    }
    sandbox-01 = {
      enabled          = true
      vm_id            = 131
      cores            = 1
      memory_dedicated = 1024
      memory_floating  = 512
      disk_size        = 15
      ip_cidr          = "10.173.1.30/24"
      ansible_group    = "sandbox_vms"
      tags             = ["sandbox", "itmo"]
    }
  }
}
