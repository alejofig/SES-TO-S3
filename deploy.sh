#!/usr/bin/env bash
set -euo pipefail

# ─── Configuración ───────────────────────────────────────────────
AWS_REGION="${AWS_REGION:-us-east-1}"
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ECR_REPO_NAME="${ECR_REPO_NAME:-email-processor}"
IMAGE_TAG="${IMAGE_TAG:-latest}"

ECR_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
IMAGE_FULL="${ECR_URI}/${ECR_REPO_NAME}:${IMAGE_TAG}"

echo "Account:  ${AWS_ACCOUNT_ID}"
echo "Region:   ${AWS_REGION}"
echo "Image:    ${IMAGE_FULL}"
echo ""

# ─── Crear repositorio ECR si no existe ──────────────────────────
if ! aws ecr describe-repositories --repository-names "${ECR_REPO_NAME}" --region "${AWS_REGION}" &>/dev/null; then
  echo "Creando repositorio ECR: ${ECR_REPO_NAME}"
  aws ecr create-repository --repository-name "${ECR_REPO_NAME}" --region "${AWS_REGION}" --image-scanning-configuration scanOnPush=true
fi

# ─── Login a ECR ─────────────────────────────────────────────────
echo "Login a ECR..."
aws ecr get-login-password --region "${AWS_REGION}" | docker login --username AWS --password-stdin "${ECR_URI}"

# ─── Build ───────────────────────────────────────────────────────
echo "Building image..."
docker build --platform linux/amd64 -t "${ECR_REPO_NAME}:${IMAGE_TAG}" .

# ─── Tag & Push ──────────────────────────────────────────────────
echo "Pushing image..."
docker tag "${ECR_REPO_NAME}:${IMAGE_TAG}" "${IMAGE_FULL}"
docker push "${IMAGE_FULL}"

echo ""
echo "Deploy completo: ${IMAGE_FULL}"
echo ""
echo "Usa este valor como ecr_image_uri en terraform.tfvars:"
echo "  ecr_image_uri = \"${IMAGE_FULL}\""
