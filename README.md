# SES Email Receiver

Recibe correos via AWS SES, parsea el contenido MIME y almacena body + adjuntos organizados en S3.

## Arquitectura

```
Route53 (MX) → SES (receipt rule) → S3 (raw) → Lambda (parser) → S3 (parsed)
```

## Estructura

```
001-SES/
├── src/email_processor/    # Paquete Python (uv)
│   ├── __init__.py
│   ├── email_parser.py     # Parser MIME (metadata, body, adjuntos)
│   └── handler.py          # Lambda handler: lee raw, parsea, guarda parsed
├── terraform/              # Infraestructura AWS
│   ├── main.tf             # Provider, data sources
│   ├── variables.tf        # Variables configurables
│   ├── ses.tf              # SES domain identity, receipt rules
│   ├── route53.tf          # MX record, verificación DNS
│   ├── s3.tf               # Buckets raw + parsed
│   ├── lambda.tf           # Lambda function + S3 trigger
│   ├── iam.tf              # Roles y políticas
│   └── outputs.tf
├── Dockerfile              # Imagen Docker para Lambda (usa uv)
├── pyproject.toml          # Proyecto uv con dependencias
└── README.md
```

## Resultado del parseo

Cada email procesado genera la siguiente estructura en el bucket parsed:

```
<message-id>/
  metadata.json       # {from, to, subject, date, message_id}
  body.txt            # text/plain
  body.html           # text/html (si existe)
  attachments/
    factura.pdf
    reporte.xlsx
```

## Setup

### 1. Instalar dependencias

```bash
uv sync
```

### 2. Configurar variables Terraform

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Editar con tus valores: dominio, zone_id, buckets, ECR image URI
```

### 3. Build y push de la imagen Lambda

```bash
docker build -t email-parser .
docker tag email-parser:latest <account_id>.dkr.ecr.<region>.amazonaws.com/email-parser:latest
docker push <account_id>.dkr.ecr.<region>.amazonaws.com/email-parser:latest
```

### 4. Deploy infraestructura

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

## Variables Terraform

| Variable | Descripcion | Default |
|---|---|---|
| `domain_name` | Dominio para recibir correos | - |
| `route53_zone_id` | Zone ID de Route53 | - |
| `aws_region` | Region AWS (debe soportar SES receiving) | `us-east-1` |
| `email_recipients` | Direcciones a recibir (ej: `["*@dominio.com"]`) | `[]` |
| `raw_bucket_name` | Bucket para emails raw | - |
| `parsed_bucket_name` | Bucket para emails parseados | - |
| `ecr_image_uri` | URI de la imagen ECR | - |

## Requisitos

- uv
- Terraform >= 1.3
- Docker
- AWS CLI configurado
- Dominio con zona hospedada en Route53
- Repositorio ECR para la imagen Lambda
