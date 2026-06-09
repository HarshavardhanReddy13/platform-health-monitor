# Platform Health Monitor

> A cloud-native operational monitoring API demonstrating end-to-end DevOps
> practices: containerisation, automated CI/CD, infrastructure as code, and
> security-first deployment to AWS.

[![CI/CD Pipeline](https://github.com/harsha343/platform-health-monitor/actions/workflows/ci-cd.yml/badge.svg)](https://github.com/harsha343/platform-health-monitor/actions)
[![Docker](https://img.shields.io/badge/docker-ready-blue?logo=docker)](https://hub.docker.com/r/harsha343/platform-health-monitor)
[![Python 3.11](https://img.shields.io/badge/python-3.11-blue?logo=python)](https://python.org)
[![AWS](https://img.shields.io/badge/deployed-AWS%20EC2-orange?logo=amazon-aws)](https://aws.amazon.com)
[![IaC](https://img.shields.io/badge/IaC-Terraform-purple?logo=terraform)](https://terraform.io)

---

## Overview

This project simulates the kind of operational monitoring service a DevOps or
Platform Engineer would build and maintain in a large-scale cloud environment.
It is designed to demonstrate:

- Automated CI/CD pipeline with GitHub Actions (lint → test → build → deploy)
- Multi-stage Docker containerisation with security best practices
- Infrastructure as Code using Terraform targeting AWS (ap-southeast-2, Sydney)
- Security scanning integrated into the pipeline (Bandit / OWASP alignment)
- Environment-aware configuration for staging and production deployments

---

## Architecture

```
Developer Push
      │
      ▼
┌─────────────────────────────────────────────────────────────────┐
│  GitHub Actions CI/CD Pipeline                                  │
│                                                                 │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │
│  │ 1. Lint &    │→ │ 2. Security  │→ │ 3. Build & Push      │  │
│  │    Test      │  │    Scan      │  │    Docker → DockerHub │  │
│  │  (flake8 +   │  │  (Bandit)    │  │    :sha + :latest     │  │
│  │   pytest)    │  │              │  │                       │  │
│  └──────────────┘  └──────────────┘  └──────────┬───────────┘  │
│                                                  │              │
│  ┌──────────────────────┐    ┌───────────────────▼──────────┐  │
│  │ 5. Deploy Production │ ←  │ 4. Deploy Staging            │  │
│  │    (requires review) │    │    (auto on merge to main)   │  │
│  │    AWS EC2           │    │    AWS EC2                   │  │
│  └──────────────────────┘    └──────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Tech Stack

| Layer              | Technology                                  |
|--------------------|---------------------------------------------|
| Application        | Python 3.11 · Flask                         |
| Containerisation   | Docker (multi-stage build)                  |
| CI/CD              | GitHub Actions                              |
| Registry           | Docker Hub                                  |
| Cloud              | AWS EC2 · ap-southeast-2 (Sydney)           |
| Infrastructure     | Terraform (IaC) · S3 remote state           |
| Security           | Bandit static analysis · non-root container |
| Testing            | pytest · pytest-cov · flake8                |

---

## API Endpoints

| Method | Endpoint   | Description                                         |
|--------|------------|-----------------------------------------------------|
| GET    | `/`        | Service info and available endpoints                |
| GET    | `/health`  | Liveness probe — used by Kubernetes / load-balancer |
| GET    | `/metrics` | Operational metrics (requests, errors, latency)     |
| GET    | `/status`  | Full platform status + deployment metadata          |

### Example: `/health`
```json
{
  "status":         "healthy",
  "uptime_seconds": 3600,
  "version":        "1.0.0",
  "timestamp":      "2025-01-01T00:00:00Z",
  "environment":    "production",
  "build_number":   "42",
  "git_commit":     "a1b2c3d"
}
```

---

## Running Locally

### With Docker (recommended)

```bash
# Build the image
docker build -t platform-health-monitor .

# Run the container
docker run -d \
  --name platform-monitor \
  -p 5000:5000 \
  -e APP_ENV=local \
  platform-health-monitor

# Test it
curl http://localhost:5000/health
```

### Without Docker

```bash
# Install dependencies
pip install -r requirements.txt

# Run the app
python app.py

# Run tests
pytest tests/ -v --cov=app
```

---

## CI/CD Pipeline

### Pipeline stages

```
Push to main or develop
        │
        ▼
  Lint (flake8)                  ← code style enforcement
        │
        ▼
  Unit Tests + Coverage          ← pytest, coverage report uploaded as artifact
        │
        ▼
  Security Scan (Bandit)         ← static analysis, report uploaded as artifact
        │
        ▼ (main branch only)
  Build Docker image             ← multi-stage build, cached layers
        │
        ▼
  Push to DockerHub              ← tagged :latest and :<git-sha>
        │
        ▼
  Deploy → Staging (auto)        ← SSH into EC2, pull new image, restart
        │
        ▼
  Deploy → Production (approval) ← GitHub environment protection rule
```

### Required GitHub Secrets

| Secret           | Description                          |
|------------------|--------------------------------------|
| `DOCKER_USERNAME`| DockerHub username                   |
| `DOCKER_TOKEN`   | DockerHub access token               |
| `STAGING_HOST`   | Staging EC2 public IP                |
| `PROD_HOST`      | Production EC2 public IP             |
| `EC2_SSH_KEY`    | Private SSH key for EC2 access       |

---

## Infrastructure (Terraform)

```bash
cd terraform

# Initialise (downloads provider, connects to S3 backend)
terraform init

# Preview changes
terraform plan -var="environment=production"

# Apply
terraform apply -var="environment=production"

# Destroy when done
terraform destroy
```

Terraform provisions:
- EC2 instance (Amazon Linux 2023, t3.micro)
- Security group (ports 22 and 5000)
- Bootstrap script (Docker install + container start)
- S3 remote state backend

---

## Security Practices Demonstrated

- **Non-root container**: app runs as `appuser`, not root
- **Multi-stage build**: build tools excluded from production image
- **Bandit scanning**: integrated into CI to catch common Python security issues
- **HEALTHCHECK**: Docker monitors container liveness automatically
- **Environment variables**: no secrets hardcoded; passed at runtime
- **Remote Terraform state**: S3 backend with server-side encryption

---

## Author

**Harshavardhan Reddy Perolla**
IT Support Engineer · Azure AZ-900 Certified · DevOps Practitioner
Brisbane, QLD · [LinkedIn](https://linkedin.com/in/harshavardhan-reddy-perolla) · [GitHub](https://github.com/harsha343)
