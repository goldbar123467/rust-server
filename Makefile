# Rust Dedicated Server Makefile
# Target: Hetzner Cloud CPX41 / Ubuntu 24.04
# Common operations for local development and deployment

.PHONY: help install start stop restart update backup wipe-map wipe-full status logs \
        tf-init tf-plan tf-apply tf-destroy tf-output \
        hcloud-create hcloud-destroy hcloud-status hcloud-ssh \
        quick-deploy validate lint clean

# Default target
help:
	@echo "Rust Dedicated Server Management (Hetzner Cloud)"
	@echo ""
	@echo "Server Operations (run on server):"
	@echo "  make install     - Run installation script (requires sudo)"
	@echo "  make start       - Start the server"
	@echo "  make stop        - Stop the server gracefully"
	@echo "  make restart     - Restart the server"
	@echo "  make update      - Update server and Oxide (requires sudo)"
	@echo "  make backup      - Create backup"
	@echo "  make wipe-map    - Wipe map only (keeps blueprints)"
	@echo "  make wipe-full   - Full wipe (map + blueprints)"
	@echo "  make status      - Check server status"
	@echo "  make logs        - Follow server logs"
	@echo ""
	@echo "Quick Deploy:"
	@echo "  make quick-deploy - Interactive one-command deployment"
	@echo ""
	@echo "Terraform Operations:"
	@echo "  make tf-init     - Initialize Terraform"
	@echo "  make tf-plan     - Plan infrastructure changes"
	@echo "  make tf-apply    - Apply infrastructure changes"
	@echo "  make tf-destroy  - Destroy infrastructure"
	@echo "  make tf-output   - Show Terraform outputs"
	@echo ""
	@echo "hcloud CLI Operations:"
	@echo "  make hcloud-create   - Create server via hcloud CLI"
	@echo "  make hcloud-destroy  - Destroy server via hcloud CLI"
	@echo "  make hcloud-status   - Show server status"
	@echo "  make hcloud-ssh      - SSH into server"
	@echo ""
	@echo "Development:"
	@echo "  make validate    - Validate all configurations"
	@echo "  make lint        - Lint scripts and terraform"
	@echo "  make clean       - Clean temporary files"

#-------------------------------------------------------------------------------
# Server Operations (run these on the server)
#-------------------------------------------------------------------------------
install:
	sudo ./scripts/install.sh

start:
	sudo systemctl start rust-server

stop:
	sudo systemctl stop rust-server

restart:
	sudo systemctl restart rust-server

update:
	sudo ./scripts/update.sh

backup:
	./scripts/backup.sh

wipe-map:
	sudo ./scripts/wipe.sh map

wipe-full:
	sudo ./scripts/wipe.sh full

status:
	@sudo systemctl status rust-server || true
	@echo ""
	@echo "Ports:"
	@ss -tulnp | grep -E '28015|28016|28082' || echo "No ports listening"

logs:
	journalctl -u rust-server -f

#-------------------------------------------------------------------------------
# Terraform Operations
#-------------------------------------------------------------------------------
tf-init:
	cd infrastructure && terraform init

tf-plan:
	cd infrastructure && terraform plan

tf-apply:
	cd infrastructure && terraform apply

tf-destroy:
	@echo "WARNING: This will destroy all infrastructure!"
	@read -p "Type 'DESTROY' to confirm: " confirm && [ "$$confirm" = "DESTROY" ]
	cd infrastructure && terraform destroy

tf-output:
	cd infrastructure && terraform output

tf-fmt:
	cd infrastructure && terraform fmt

tf-validate:
	cd infrastructure && terraform validate

#-------------------------------------------------------------------------------
# Quick Deploy (Interactive)
#-------------------------------------------------------------------------------
quick-deploy:
	./scripts/quick-deploy.sh

#-------------------------------------------------------------------------------
# hcloud CLI Operations
#-------------------------------------------------------------------------------
hcloud-create:
	./scripts/hcloud-setup.sh create

hcloud-destroy:
	./scripts/hcloud-setup.sh destroy

hcloud-status:
	./scripts/hcloud-setup.sh status

hcloud-ssh:
	./scripts/hcloud-setup.sh ssh

#-------------------------------------------------------------------------------
# Development & Validation
#-------------------------------------------------------------------------------
validate: validate-scripts validate-terraform
	@echo "All validations passed!"

validate-scripts:
	@echo "Validating shell scripts..."
	@for script in scripts/*.sh; do \
		echo "  Checking $$script..."; \
		bash -n "$$script" || exit 1; \
	done
	@echo "Shell scripts OK"

validate-terraform:
	@echo "Validating Terraform..."
	@cd infrastructure && terraform fmt -check && terraform validate
	@echo "Terraform OK"

lint:
	@echo "Linting..."
	@if command -v shellcheck &>/dev/null; then \
		shellcheck scripts/*.sh || true; \
	else \
		echo "shellcheck not installed, skipping"; \
	fi
	@cd infrastructure && terraform fmt -diff

clean:
	@echo "Cleaning temporary files..."
	rm -f /tmp/oxide.zip
	rm -f infrastructure/.terraform.lock.hcl
	rm -rf infrastructure/.terraform
	@echo "Clean complete"

#-------------------------------------------------------------------------------
# Quick Setup Commands
#-------------------------------------------------------------------------------
setup-local:
	@echo "Setting up local development environment..."
	@if [ ! -f infrastructure/terraform.tfvars ]; then \
		cp infrastructure/terraform.tfvars.example infrastructure/terraform.tfvars; \
		echo "Created terraform.tfvars - edit with your values"; \
	fi
	@chmod +x scripts/*.sh
	@echo "Setup complete!"

show-costs:
	@echo "Hetzner Cloud Pricing (approximate):"
	@echo ""
	@echo "  CPX31 (4 vCPU, 8GB):   ~\$$13/month - 25 players"
	@echo "  CPX41 (8 vCPU, 16GB):  ~\$$25/month - 50 players"
	@echo "  CPX51 (16 vCPU, 32GB): ~\$$50/month - 100 players"
	@echo ""
	@echo "Locations: ash (US East), hil (US West), fsn1/nbg1/hel1 (EU)"
