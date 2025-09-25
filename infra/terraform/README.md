# Mini IaC Frontend (S3 + CloudFront)

## Pasos
```bash
cd infra/terraform
terraform init
terraform apply -var-file="qa.tfvars" -auto-approve
```
Salidas:
- bucket_name → usa `aws s3 sync ../../frontend s3://<bucket> --delete`
- cloudfront_domain → abre esta URL

## Estado remoto (opcional)
1) Crea bucket S3 y tabla DynamoDB (LockID). 2) Descomenta backend en `main.tf`. 3) `terraform init -migrate-state`

## Producción
- Luego puedes agregar ACM + dominio con Route53 y reemplazar `cloudfront_default_certificate` por tu `acm_certificate_arn`.
