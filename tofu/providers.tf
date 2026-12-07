data "sops_file" "proxmox_secrets" {
  source_file = "${path.module}/secrets.sops.yaml"
}

provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = data.sops_file.proxmox_secrets.data["proxmox_api_token"]
  insecure  = var.proxmox_tls_insecure

  ssh {
    agent    = true
    username = var.proxmox_ssh_user

    node {
      name    = var.proxmox_node_name
      address = var.proxmox_ssh_address
    }
  }
}
