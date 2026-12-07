resource "proxmox_virtual_environment_download_file" "debian_13_cloud_img" {
  content_type = "import"
  datastore_id = var.iso_datastore_id
  node_name    = var.proxmox_node_name
  url          = var.debian_cloud_image_url
  file_name    = "debian-13-genericcloud-amd64.qcow2"
}

resource "proxmox_virtual_environment_file" "cloud_init_guest_agent" {
  content_type = "snippets"
  datastore_id = var.iso_datastore_id
  node_name    = var.proxmox_node_name

  source_raw {
    file_name = "debian-guest-agent-vendor.yaml"
    data      = <<-EOF
      #cloud-config
      package_update: true
      packages:
        - qemu-guest-agent
      runcmd:
        - systemctl enable --now qemu-guest-agent
    EOF
  }
}
