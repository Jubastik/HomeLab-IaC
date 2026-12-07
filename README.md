# HomeLab-IaC

Портативная хоумлаба на Proxmox VE 9.3, AmneziaWG 3.1, OpenTofu и Ansible.

## Архитектура

- **VPS, `10.10.8.1`**: хаб AmneziaWG 3.1 на `41284/udp`, публичный вход Zoraxy на `80/tcp`, `443/tcp`, `33553/tcp`, агент Dockge на `10.10.8.1:5001`, файрвол `nftables`, CrowdSec с `crowdsec-firewall-bouncer-nftables`.
- **Proxmox VE 9.3, узел `pve1` на `10.10.8.2`**: `vmbr0` по DHCP, служебный `vmbr99` `10.173.254.1/30`, SDN Simple Zone `vnet0` `10.173.1.1/24`, `amneziawg-go`, KSM через `ksmtuned`, `nftables` с динамическим `masquerade` на `vmbr0`.
- **Рабочие ВМ `10.173.1.0/24`**: KVM-ВМ на Debian 13 cloud-image с `cloud-init`, `qemu-guest-agent` и memory ballooning. Основная ВМ `docker-01` с адресом `10.173.1.10` работает с Docker `userns-remap: default` и главным интерфейсом Dockge на `:5001`.
- **Ноутбук администратора, `10.10.8.3`**: AmneziaVPN `5.0.1.5+` со split tunneling для `10.10.8.0/24, 10.173.0.0/16`.
- **DNS**: публичные записи `*.int.<DOMAIN>` указывают на приватные IP `10.10.8.x` и `10.173.1.x`.

## Порядок развертывания

### 0. Локальное окружение на Mac

```bash
brew install opentofu ansible sops age
make check-tools
make collections
```

Создать ключ `age` в `~/.config/sops/age/keys.txt`, добавить переменную `SOPS_AGE_KEY_FILE` в `~/.zshrc` и обновить публичный ключ в `.sops.yaml`:

```bash
mkdir -p ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt
echo 'export SOPS_AGE_KEY_FILE="$HOME/.config/sops/age/keys.txt"' >> ~/.zshrc
source ~/.zshrc
```

Подготовить переменные и секреты:

1. Указать реальный IP VPS и домен в `ansible/inventory/group_vars/all/network.yml`.
2. Создать и зашифровать `ansible/inventory/group_vars/all/secrets.sops.yml` на базе `.example` с ключами AmneziaWG.
3. Создать `tofu/terraform.tfvars` на базе `tofu/terraform.tfvars.example`.

### 1. Этап 1 - VPS Bootstrap


```bash
make vps-bootstrap
```

После завершения импортировать сгенерированный `laptop_awg0.conf` в AmneziaVPN и проверить доступ по VPN:

```bash
ssh artem@10.10.8.1
```

### 2. Этап 2 - VPS Lockdown

Запускать только после проверки входа на `10.10.8.1`:

```bash
make vps-lockdown
```

Закрывает `22/tcp`, `5001`, `5002`, `5003`, `35601` на `enp3s0`, отключает `ufw`, включает `nftables` и CrowdSec.

### 3. Этап 3 - Proxmox VE 9.3

Установить Proxmox VE 9.3 с ISO на `ext4 + LVM-thin` в хранилищах `local` и `local-lvm`, скопировать SSH-ключ на хост командой `ssh-copy-id root@<локальный_IP_pve1>` и запустить настройку:

```bash
make proxmox PVE_HOST=<локальный_IP_pve1>
```

Если не нужен доступ по `vmbr0` из локальной сети, добавить `-e pve_allow_lan_admin=false`.

Проверить вход с ноутбука через VPN на `https://10.10.8.2:8006` и создать API-токен `opentofu@pve!iac` с ролью Administrator или набором ролей PVEAdmin, PVEDatastoreAdmin и SDNAdmin. Сохранить токен в `tofu/secrets.sops.yaml` и зашифровать командой `sops -e -i tofu/secrets.sops.yaml`.

### 4. Этап 4 - ВМ и основной Dockge

Перед запуском OpenTofu убедиться, что в `ssh-add` загружен ключ от Proxmox для передачи cloud-init snippet:

```bash
make tofu-init
make tofu-plan
make tofu-apply
make workloads
```

На `docker-01` включен `userns-remap: default`, а Dockge работает с `userns_mode: "host"`. Для новых стеков в Dockge использовать именованные Docker-тома по примеру из `stacks/workloads/examples/`, чтобы избежать ошибок с правами доступа.

Открыть основной Dockge по адресу `http://10.173.1.10:5001` и добавить VPS как агента по `http://10.10.8.1:5001`.

### 5. Этап 5 - Zoraxy

Открыть Zoraxy UI по адресу `http://10.10.8.1:5002`, направить публичные домены на `10.173.1.x:<port>` и добавить внутренние сервисы, включая `itmo_ical` на `:35601`, за Access Control / IP Whitelist для `10.10.8.0/24, 10.173.0.0/16`.
