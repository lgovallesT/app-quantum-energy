# ==== CONFIG ======================================================
TF_IMAGE      ?= hashicorp/terraform:1.6.6
AWS_IMAGE     ?= amazon/aws-cli:2.17.0
AWS_PROFILE   ?= default
AWS_REGION    ?= us-east-1

TF_DIR        ?= infra/terraform
TF_VARS_FILE  ?= qa.tfvars# cambia a prod.tfvars cuando toque
FRONTEND_DIR  ?= frontend

# ==== Rutas host (cross-platform) ================================
HOST_ROOT   := $(CURDIR)

# Detecta Windows vs Unix y resuelve ~/.aws
ifeq ($(OS),Windows_NT)
  # Docker en Windows entiende rutas de tipo C:/Users/...
  AWS_DIR := $(USERPROFILE)/.aws
else
  AWS_DIR := $(HOME)/.aws
endif

# ==== Helpers =====================================================
DOCKER_TF = docker run --rm \
  -v "$(HOST_ROOT)/$(TF_DIR):/work" -w /work \
  -v "$(AWS_DIR):/root/.aws:ro" \
  -e AWS_PROFILE=$(AWS_PROFILE) -e AWS_REGION=$(AWS_REGION) \
  $(TF_IMAGE)

DOCKER_AWS = docker run --rm \
  -v "$(AWS_DIR):/root/.aws:ro" \
  -e AWS_PROFILE=$(AWS_PROFILE) -e AWS_REGION=$(AWS_REGION) \
  $(AWS_IMAGE)

# ==== HELP ========================================================
.PHONY: help
help:
	@echo "Comandos disponibles:"
	@echo "  make print           -> muestra config efectiva"
	@echo "  make tf-init         -> terraform init (en contenedor)"
	@echo "  make tf-fmt          -> terraform fmt -recursive (formatea)"
	@echo "  make tf-validate     -> terraform validate"
	@echo "  make tf-plan         -> terraform plan -var-file=$(TF_VARS_FILE)"
	@echo "  make tf-apply        -> terraform apply -auto-approve -var-file=$(TF_VARS_FILE)"
	@echo "  make tf-destroy      -> terraform destroy -auto-approve -var-file=$(TF_VARS_FILE)"
	@echo "  make tf-outputs      -> terraform output"
	@echo "  make bucket          -> imprime bucket_name (output)"
	@echo "  make domain          -> imprime cloudfront_domain (output)"
	@echo "  make upload          -> aws s3 sync ./$(FRONTEND_DIR) -> s3://$$(make -s bucket)"
	@echo "  make invalidate      -> cloudfront create-invalidation (requiere CF_DIST_ID=...)"
	@echo "  make invalidate-auto -> obtiene CF_DIST_ID de outputs (si existe) y hace invalidación"

# ==== INFO / DEBUG ===============================================
.PHONY: print
print:
	@echo "TF_IMAGE      = $(TF_IMAGE)"
	@echo "AWS_IMAGE     = $(AWS_IMAGE)"
	@echo "AWS_PROFILE   = $(AWS_PROFILE)"
	@echo "AWS_REGION    = $(AWS_REGION)"
	@echo "TF_DIR        = $(TF_DIR)"
	@echo "TF_VARS_FILE  = $(TF_VARS_FILE)"
	@echo "FRONTEND_DIR  = $(FRONTEND_DIR)"
	@echo "HOST_ROOT     = $(HOST_ROOT)"
	@echo "AWS_DIR       = $(AWS_DIR)"

# ==== TERRAFORM (en Docker) ======================================
.PHONY: tf-init tf-fmt tf-validate tf-plan tf-apply tf-destroy tf-outputs
tf-init:
	$(DOCKER_TF) init

tf-fmt:
	$(DOCKER_TF) fmt -recursive

tf-validate:
	$(DOCKER_TF) validate

tf-plan:
	$(DOCKER_TF) plan -var-file="$(TF_VARS_FILE)"

tf-apply:
	$(DOCKER_TF) apply -auto-approve -var-file="$(TF_VARS_FILE)"

tf-destroy:
	$(DOCKER_TF) destroy -auto-approve -var-file="$(TF_VARS_FILE)"

tf-outputs:
	$(DOCKER_TF) output

# ==== OUTPUTS Útiles =============================================
.PHONY: bucket domain
bucket:
	@$(DOCKER_TF) output -raw bucket_name

domain:
	@$(DOCKER_TF) output -raw cloudfront_domain

# ==== AWS CLI (en Docker) ========================================
.PHONY: upload invalidate invalidate-auto
upload:
	$(eval BUCKET_NAME := $(shell $(MAKE) -s bucket))
	@echo "Sincronizando ./$(FRONTEND_DIR) -> s3://$(BUCKET_NAME)"
	$(DOCKER_AWS) s3 sync "/site" "s3://$(BUCKET_NAME)" --delete \
	  -v \
	  -v "$(HOST_ROOT)/$(FRONTEND_DIR):/site"

# Nota: CloudFront API requiere CF_DIST_ID; puedes sacar este ID como output TF si lo agregas.
invalidate:
ifndef CF_DIST_ID
	$(error Debes pasar CF_DIST_ID, ej: make invalidate CF_DIST_ID=E123ABC456)
endif
	$(DOCKER_AWS) cloudfront create-invalidation --distribution-id $(CF_DIST_ID) --paths "/*"

# Intenta obtener CF_DIST_ID desde un output 'cloudfront_distribution_id' si existe
invalidate-auto:
	$(eval CF_DIST_ID := $(shell $(DOCKER_TF) output -raw cloudfront_distribution_id 2>/dev/null))
	@if [ -z "$(CF_DIST_ID)" ]; then \
	  echo "No se encontró output 'cloudfront_distribution_id'. Usa: make invalidate CF_DIST_ID=..."; \
	  exit 1; \
	fi
	@echo "Invalidando CF_DIST_ID=$(CF_DIST_ID)"
	$(DOCKER_AWS) cloudfront create-invalidation --distribution-id $(CF_DIST_ID) --paths "/*"

print:
	@echo "TF_DIR=$(TF_DIR)"
	@ls -la "$(TF_DIR)"