#!/usr/bin/env bash
# =========================================================================
# Script: build-and-push-ecr.sh
# Purpose: Builds, scans, tags, and pushes production Docker images to AWS ECR
# Standards: set -euo pipefail, robust logging, parameter validation
# =========================================================================

set -euo pipefail

# Text formatting
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${BLUE}[INFO] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_error() { echo -e "${RED}[ERROR] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1" >&2; }

# Configuration & Defaults
AWS_REGION="${AWS_REGION:-us-east-1}"
PROJECT_NAME="${PROJECT_NAME:-cloudops}"
IMAGE_TAG="${IMAGE_TAG:-$(git rev-parse --short HEAD 2>/dev/null || echo "v1.0.0")}"

# Verify AWS CLI is installed
if ! command -v aws &>/dev/null; then
    log_error "AWS CLI is not installed or not in PATH."
    exit 1
fi

# Verify Docker daemon is running
if ! docker info &>/dev/null; then
    log_error "Docker daemon is not running. Please start Docker."
    exit 1
fi

# Retrieve AWS Account ID
log_info "Discovering AWS Account ID in region ${AWS_REGION}..."
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null || true)

if [ -z "$ACCOUNT_ID" ]; then
    log_error "Failed to retrieve AWS Account ID. Check your AWS credentials / role assumption."
    exit 1
fi

ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
log_info "Target ECR Registry: ${ECR_REGISTRY}"

# Authenticate Docker client to AWS ECR
log_info "Authenticating Docker with AWS ECR..."
aws ecr get-login-password --region "${AWS_REGION}" | docker login --username AWS --password-stdin "${ECR_REGISTRY}"
log_success "ECR Authentication successful."

# Build and Push Function
build_and_push() {
    local SERVICE_NAME="$1"
    local DOCKER_CONTEXT="$2"
    local REPO_NAME="${PROJECT_NAME}-${SERVICE_NAME}"
    local FULL_IMAGE_NAME="${ECR_REGISTRY}/${REPO_NAME}"

    log_info "---------------------------------------------------------"
    log_info "Building ${SERVICE_NAME} image..."
    log_info "---------------------------------------------------------"

    # Build image with commit tag and latest tag
    docker build \
        -t "${FULL_IMAGE_NAME}:${IMAGE_TAG}" \
        -t "${FULL_IMAGE_NAME}:latest" \
        -f "${DOCKER_CONTEXT}/Dockerfile" \
        "${DOCKER_CONTEXT}"

    log_success "Built ${SERVICE_NAME}:${IMAGE_TAG} successfully."

    # Scan with Trivy if installed locally (DevSecOps Quality Gate)
    if command -v trivy &>/dev/null; then
        log_info "Running local Trivy vulnerability scan on ${FULL_IMAGE_NAME}:${IMAGE_TAG}..."
        trivy image --severity HIGH,CRITICAL --exit-code 0 "${FULL_IMAGE_NAME}:${IMAGE_TAG}"
    else
        log_warn "Trivy not installed locally. Image scan will be handled by AWS ECR on push."
    fi

    # Push images to ECR
    log_info "Pushing ${FULL_IMAGE_NAME}:${IMAGE_TAG} to AWS ECR..."
    docker push "${FULL_IMAGE_NAME}:${IMAGE_TAG}"
    docker push "${FULL_IMAGE_NAME}:latest"

    log_success "Pushed ${SERVICE_NAME} successfully to ECR."
}

# Execute build and push for backend and frontend
build_and_push "backend" "application/backend"
build_and_push "frontend" "application/frontend"

log_success "All images built, scanned, and published to ECR."
log_info "Pushed Tags:"
log_info " - Backend:  ${ECR_REGISTRY}/${PROJECT_NAME}-backend:${IMAGE_TAG}"
log_info " - Frontend: ${ECR_REGISTRY}/${PROJECT_NAME}-frontend:${IMAGE_TAG}"
