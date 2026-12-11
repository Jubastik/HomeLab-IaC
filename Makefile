SHELL := /bin/zsh
ANSIBLE_DIR := ansible
TOFU_DIR := tofu

.PHONY: help check-tools collections vps-bootstrap vps-lockdown proxmox tofu-init tofu-plan tofu-apply workloads managed-data monitoring k3s deploy-all

help:
	@echo "Доступные цели:"
	@echo "  make check-tools   - проверить наличие tofu, ansible, sops, age"
	@echo "  make collections   - установить коллекции Ansible из requirements.yml"
	@echo "  make vps-bootstrap - Этап 1: настроить AmneziaWG, Dockge и Zoraxy на VPS по публичному IP"
	@echo "  make vps-lockdown  - Этап 2: включить nftables и CrowdSec, закрыть 22/tcp на enp3s0; запуск по 10.10.8.1"
	@echo "  make proxmox       - Этап 3: настроить pve1, при первом запуске передать PVE_HOST=<ip>"
	@echo "  make tofu-init     - инициализировать OpenTofu"
	@echo "  make tofu-plan     - показать план OpenTofu"
	@echo "  make tofu-apply    - создать или обновить ВМ и сгенерировать ansible/inventory/tofu_hosts.yml"
	@echo "  make workloads     - Этап 4: настроить Docker VM, Dockge и стек PostgreSQL/PgBouncer/Kafka"
	@echo "  make managed-data  - Этап 4b: развернуть или обновить только стек PostgreSQL/PgBouncer/Kafka на docker-01"
	@echo "  make monitoring    - Этап 4c: развернуть или обновить стек мониторинга (Prometheus/Loki/Grafana) на docker-01"
	@echo "  make k3s           - Этап 5: установить k3s (--disable traefik) и self-managed ArgoCD на k3s-01"

check-tools:
	@for cmd in tofu ansible-playbook ansible-galaxy sops age ssh; do \
		command -v $$cmd >/dev/null 2>&1 || { echo "Не найдена утилита: $$cmd"; exit 1; }; \
	done
	@echo "Все необходимые утилиты установлены."

collections:
	cd $(ANSIBLE_DIR) && ansible-galaxy collection install -r requirements.yml

vps-bootstrap:
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/01_vps_bootstrap.yml -e vps_bootstrap_mode=true

vps-lockdown:
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/02_vps_lockdown.yml

proxmox:
ifdef PVE_HOST
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/03_proxmox_host.yml -l pve1 -e pve_bootstrap_host=$(PVE_HOST)
else
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/03_proxmox_host.yml
endif

tofu-init:
	cd $(TOFU_DIR) && tofu init

tofu-plan:
	cd $(TOFU_DIR) && tofu plan

tofu-apply:
	cd $(TOFU_DIR) && tofu apply

workloads:
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/04_workloads.yml

managed-data:
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/04_workloads.yml --tags managed-data

monitoring:
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/04_workloads.yml --tags monitoring

k3s:
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/05_k3s.yml

deploy-all: vps-lockdown proxmox tofu-apply workloads k3s
