locals {
  enabled_vms = { for name, cfg in var.vms : name => cfg if cfg.enabled }
}

resource "proxmox_virtual_environment_vm" "vm" {
  for_each = local.enabled_vms

  name          = each.key
  node_name     = var.proxmox_node_name
  vm_id         = each.value.vm_id
  tags          = each.value.tags
  on_boot       = true
  started       = true
  scsi_hardware = "virtio-scsi-single"

  agent {
    enabled = true
  }

  cpu {
    cores = each.value.cores
    type  = "host"
  }

  # dedicated - максимум RAM, floating - минимум при сжатии balloon; 0 < floating <= dedicated
  memory {
    dedicated = each.value.memory_dedicated
    floating  = each.value.memory_floating
  }

  operating_system {
    type = "l26"
  }

  serial_device {
    device = "socket"
  }

  disk {
    datastore_id = var.vm_datastore_id
    import_from  = proxmox_virtual_environment_download_file.debian_13_cloud_img.id
    interface    = "scsi0"
    iothread     = true
    discard      = "on"
    size         = each.value.disk_size
  }

  network_device {
    bridge = var.sdn_vnet
    model  = "virtio"
  }

  initialization {
    datastore_id        = var.vm_datastore_id
    vendor_data_file_id = proxmox_virtual_environment_file.cloud_init_guest_agent.id

    ip_config {
      ipv4 {
        address = each.value.ip_cidr
        gateway = var.sdn_gateway
      }
    }

    dns {
      servers = var.vm_dns_servers
    }

    user_account {
      username = var.vm_ssh_user
      keys     = [trimspace(var.vm_ssh_public_key)]
    }
  }
}
