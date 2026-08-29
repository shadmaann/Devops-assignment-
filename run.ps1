# =========================================================================
# CloudOps Core — Windows PowerShell Platform Runner (run.ps1)
# Native PowerShell runner providing all Makefile targets on Windows
# =========================================================================

param (
    [Parameter(Position=0)]
    [string]$Target = "help",
    [string]$Env = "dev"
)

$ErrorActionPreference = "Stop"

function Show-Help {
    Write-Host "=========================================================" -ForegroundColor Cyan
    Write-Host "       CLOUDOPS CORE -- POWERSHELL RUNNER (run.ps1)       " -ForegroundColor Cyan
    Write-Host "=========================================================" -ForegroundColor Cyan
    Write-Host " Usage: .\run.ps1 [target] [-Env dev|prod]"
    Write-Host ""
    Write-Host " Available Targets:" -ForegroundColor Yellow
    Write-Host "   help              - Display this help message"
    Write-Host "   setup             - Install Node.js dependencies"
    Write-Host "   test              - Run backend unit tests"
    Write-Host "   build             - Build frontend production React bundle"
    Write-Host "   docker-build      - Build all Docker images"
    Write-Host "   docker-up         - Start local Docker Compose stack"
    Write-Host "   docker-down       - Stop and remove local Docker Compose containers"
    Write-Host "   docker-logs       - Tail logs of all Docker Compose services"
    Write-Host "   terraform-init    - Initialize Terraform providers and state"
    Write-Host "   terraform-plan    - Preview Terraform changes for environment"
    Write-Host "   terraform-apply   - Apply Terraform infrastructure changes"
    Write-Host "   terraform-destroy - Destroy Terraform cloud resources"
    Write-Host "   k8s-deploy        - Deploy application via Helm to Kubernetes"
    Write-Host "   k8s-delete        - Uninstall application from Kubernetes"
    Write-Host "   clean             - Clean temporary files and caches"
    Write-Host "=========================================================" -ForegroundColor Cyan
}

$CurrentDir = Get-Location

switch ($Target.ToLower()) {
    "help" {
        Show-Help
    }
    "setup" {
        Write-Host "[INFO] Installing backend dependencies..." -ForegroundColor Blue
        Set-Location "$CurrentDir/application/backend"
        npm.cmd ci
        Write-Host "[INFO] Installing frontend dependencies..." -ForegroundColor Blue
        Set-Location "$CurrentDir/application/frontend"
        npm.cmd ci
        Set-Location $CurrentDir
        Write-Host "[SUCCESS] Setup complete." -ForegroundColor Green
    }
    "test" {
        Write-Host "[INFO] Running backend unit tests..." -ForegroundColor Blue
        Set-Location "$CurrentDir/application/backend"
        npm.cmd test
        Set-Location $CurrentDir
        Write-Host "[SUCCESS] Tests completed." -ForegroundColor Green
    }
    "build" {
        Write-Host "[INFO] Building frontend production bundle..." -ForegroundColor Blue
        Set-Location "$CurrentDir/application/frontend"
        npm.cmd run build
        Set-Location $CurrentDir
        Write-Host "[SUCCESS] Build completed in application/frontend/build/" -ForegroundColor Green
    }
    "docker-build" {
        Write-Host "[INFO] Building Docker images..." -ForegroundColor Blue
        docker compose build
    }
    "docker-up" {
        Write-Host "[INFO] Starting Docker Compose services..." -ForegroundColor Blue
        docker compose up -d
    }
    "docker-down" {
        Write-Host "[INFO] Stopping Docker Compose services..." -ForegroundColor Blue
        docker compose down
    }
    "docker-logs" {
        docker compose logs -f
    }
    "terraform-init" {
        Write-Host "[INFO] Initializing Terraform..." -ForegroundColor Blue
        terraform -chdir=terraform init
    }
    "terraform-plan" {
        Write-Host "[INFO] Planning Terraform for environment: $Env..." -ForegroundColor Blue
        terraform -chdir=terraform plan -var-file="environments/$Env/terraform.tfvars"
    }
    "terraform-apply" {
        Write-Host "[INFO] Applying Terraform for environment: $Env..." -ForegroundColor Blue
        terraform -chdir=terraform apply -var-file="environments/$Env/terraform.tfvars" -auto-approve
    }
    "terraform-destroy" {
        Write-Host "[INFO] Destroying Terraform for environment: $Env..." -ForegroundColor Blue
        terraform -chdir=terraform destroy -var-file="environments/$Env/terraform.tfvars" -auto-approve
    }
    "k8s-deploy" {
        Write-Host "[INFO] Deploying Helm release to namespace cloudops..." -ForegroundColor Blue
        helm upgrade --install cloudops helm/application/ -f "helm/application/values-$Env.yaml" --namespace cloudops --create-namespace --wait --timeout 5m
    }
    "k8s-delete" {
        Write-Host "[INFO] Uninstalling Helm release cloudops..." -ForegroundColor Blue
        helm uninstall cloudops --namespace cloudops
    }
    "clean" {
        Write-Host "[INFO] Cleaning temporary files..." -ForegroundColor Blue
        if (Test-Path "application/frontend/build") {
            Remove-Item -Recurse -Force "application/frontend/build"
        }
        Write-Host "[SUCCESS] Clean complete." -ForegroundColor Green
    }
    default {
        Write-Host "[ERROR] Unknown target: $Target" -ForegroundColor Red
        Show-Help
    }
}
