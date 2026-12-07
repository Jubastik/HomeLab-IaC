locals {
  ansible_groups = ["docker_hosts", "k3s_nodes", "sandbox_vms"]

  inventory_yaml = yamlencode({
    all = {
      children = {
        for grp in local.ansible_groups : grp => {
          hosts = {
            for name, cfg in local.enabled_vms : name => {
              ansible_host   = split("/", cfg.ip_cidr)[0]
              ansible_user   = var.vm_ssh_user
              ansible_become = true
            } if cfg.ansible_group == grp
          }
        }
      }
    }
  })
}

resource "local_file" "tofu_hosts" {
  filename        = "${path.module}/../ansible/inventory/tofu_hosts.yml"
  file_permission = "0644"
  content         = "# Автоматически сгенерировано OpenTofu, не редактировать вручную\n${local.inventory_yaml}"
}

output "vm_ips" {
  description = "Назначенные IP-адреса активных ВМ"
  value       = { for name, cfg in local.enabled_vms : name => split("/", cfg.ip_cidr)[0] }
}
