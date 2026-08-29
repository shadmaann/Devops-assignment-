# =========================================================================
# Makefile — CloudOps Core Platform Automation
# =========================================================================

.PHONY: help setup test lint build docker-build docker-up docker-down \
        terraform-init terraform-plan terraform-apply terraform-destroy \
        helm-lint k8s-deploy k8s-delete security-scan clean

SHELL := /bin/bash
PROJECT_NAME := cloudops
ENV := dev

help: ## Display this help message
	@echo "========================================================="
	@echo "           CLOUDOPS CORE — MAKEFILE TARGETS              "
	@echo "========================================================="
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-22s\033[0m %s\n", $$1, $$2}'

# =========================================================================
# 1. LOCAL DEVELOPMENT & TESTING
# =========================================================================
setup: ## Install all local dependencies (Node.js & Python)
	@echo "[INFO] Installing Backend dependencies..."
	@cd application/backend && npm ci
	@echo "[INFO] Installing Frontend dependencies..."
	@cd application/frontend && npm ci
	@echo "[INFO] Installing Python SRE requirements..."
	@pip install -r python/requirements.txt

test: ## Run unit and integration tests for frontend and backend
	@echo "[INFO] Running Backend Tests..."
	@cd application/backend && npm test
	@echo "[INFO] Running Frontend Tests..."
	@cd application/frontend && npm test -- --watchAll=false

lint: ## Run linters across application and IaC
	@echo "[INFO] Checking Terraform formatting..."
	@terraform -chdir=terraform fmt -check -recursive
	@echo "[INFO] Linting Helm chart..."
	@helm lint helm/application/

# =========================================================================
# 2. DOCKER & CONTAINER ORCHESTRATION
# =========================================================================
docker-build: ## Build all Docker multi-stage production images
	@echo "[INFO] Building Docker images..."
	@docker compose build

docker-up: ## Start local multi-tier stack with Docker Compose
	@echo "[INFO] Starting containers in background..."
	@docker compose up -d

docker-down: ## Stop and remove local Docker Compose containers
	@echo "[INFO] Stopping containers..."
	@docker compose down

docker-logs: ## Tail logs for all running Docker Compose services
	@docker compose logs -f

# =========================================================================
# 3. TERRAFORM INFRASTRUCTURE AS CODE
# =========================================================================
terraform-init: ## Initialize Terraform providers and backend
	@echo "[INFO] Initializing Terraform..."
	@terraform -chdir=terraform init

terraform-plan: ## Run Terraform execution plan for current environment
	@echo "[INFO] Planning Terraform infrastructure for environment: $(ENV)..."
	@terraform -chdir=terraform plan -var-file="environments/$(ENV)/terraform.tfvars"

terraform-apply: ## Apply Terraform infrastructure changes
	@echo "[INFO] Applying Terraform infrastructure for environment: $(ENV)..."
	@terraform -chdir=terraform apply -var-file="environments/$(ENV)/terraform.tfvars" -auto-approve

terraform-destroy: ## Destroy all provisioned Terraform cloud resources (FinOps)
	@echo "[INFO] Destroying Terraform resources for environment: $(ENV)..."
	@terraform -chdir=terraform destroy -var-file="environments/$(ENV)/terraform.tfvars" -auto-approve

# =========================================================================
# 4. KUBERNETES & HELM DEPLOYMENTS
# =========================================================================
helm-lint: ## Validate and dry-run template the Helm chart
	@helm lint helm/application/
	@helm template cloudops-dev helm/application/ -f helm/application/values-dev.yaml > /dev/null

k8s-deploy: ## Deploy the application stack to Kubernetes via Helm
	@echo "[INFO] Deploying application to Kubernetes namespace 'cloudops'..."
	@helm upgrade --install cloudops helm/application/ \
		-f helm/application/values-$(ENV).yaml \
		--namespace cloudops \
		--create-namespace \
		--wait \
		--timeout 5m

k8s-delete: ## Uninstall the application release from Kubernetes
	@echo "[INFO] Deleting application from Kubernetes..."
	@helm uninstall cloudops --namespace cloudops || true

# =========================================================================
# 5. DEVSECOPS & QUALITY GATES
# =========================================================================
security-scan: ## Execute comprehensive DevSecOps security scan
	@bash scripts/security-audit.sh

clean: ## Clean all temporary files, logs, and build artifacts
	@bash scripts/cleanup-unused-resources.sh
