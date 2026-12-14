<<<<<<< HEAD
# observability
=======
# Enterprise Observability Stack

A production-ready monitoring and observability stack built on Prometheus, Grafana, Loki, Tempo, and OpenTelemetry for enterprise-scale applications.

## Overview

This repository contains the complete infrastructure code for deploying an enterprise-grade observability stack on Kubernetes with AWS integration. The stack provides:

- **Metrics Collection & Storage**: Prometheus with Thanos for long-term storage
- **Log Aggregation**: Loki with S3 backend
- **Distributed Tracing**: Tempo with S3 storage
- **Unified Collection**: OpenTelemetry Collector
- **Visualization**: Grafana with auto-provisioned dashboards
- **Alert Management**: Alertmanager with high-availability routing
- **Cloud-Native Integration**: AWS S3, IAM, KMS, CloudWatch

## Quick Start

```bash
# Clone and navigate
cd observability-stack

# Install prerequisites
./scripts/setup-prerequisites.sh

# Install the stack
./install-stack.sh
```

## Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                        CLOUD NATIVE ARCHITECTURE                      │
├─────────────────────────────────────────────────────────────────────┤
│  EKS Cluster(s)       │        AWS Managed Services                  │
│  ┌─────────────────┐  │    ┌─────────────────────────────────┐    │
│  │ Monitoring NS   │  │    │  S3 (Long-term Storage)         │    │
│  │                 │  │    │  CloudWatch (Metrics)           │    │
│  │ ┌─────────────┐ │  │    │  KMS (Encryption)               │    │
│  │ │ OTel        │ │  │    │  IAM (IRSA)                     │    │
│  │ │ Collector   │ │  │    │  EventBridge (Alert Routing)    │    │
│  │ └──────┬──────┘ │  │    └─────────────────────────────────┘    │
│  │        │        │  │                                             │
│  │  ┌─────▼──────┐ │  │                                             │
│  │  │ Prometheus │ │  │                                             │
│  │  │ + Thanos   │ │  │                                             │
│  │  └─────┬──────┘ │  │                                             │
│  │        │        │  │                                             │
│  │  ┌─────▼──────┐ │  │                                             │
│  │  │ Grafana    │ │  │                                             │
│  │  │ (UI)       │ │  │                                             │
│  │  └────────────┘ │  │                                             │
│  └─────────────────┘  │                                             │
│                       │                                             │
│  ┌─────────────────┐  │                                             │
│  │ Loki            │  │                                             │
│  │ Tempo           │  │                                             │
│  │ Alertmanager    │  │                                             │
│  └─────────────────┘  │                                             │
└───────────────────────┴─────────────────────────────────────────────┘
```

## Components

| Component | Version | Purpose |
|-----------|---------|---------|
| Prometheus | v2.50+ | Metrics collection and alerting |
| Thanos | v0.36+ | Long-term storage, HA, Federation |
| Grafana | v10+ | Dashboards and visualization |
| Loki | v2.9+ | Log aggregation |
| Tempo | v2.5+ | Distributed tracing |
| OTel Collector | v0.96+ | Universal telemetry collector |
| Alertmanager | v0.26+ | Alert routing and inhibition |

## Project Structure

```
observability-stack-k8s/
├── Chart.yaml                     # Helm chart definition
├── values.yaml                    # Default Helm values
├── values-monitoring.yaml         # Production values
├── install-stack.sh               # Installation script
├── NAMESPACE.yaml                 # Kubernetes namespace
├── service-account.yaml           # Service accounts
├── base/                         # Base Kubernetes manifests
│   └── monitoring/
│       ├── namespace.yaml
│       ├── service-account.yaml
│       ├── otel-collector-config.yaml
│       ├── otel-collector-deployment.yaml
│       ├── prometheus-config.yaml
│       ├── alertmanager-config.yaml
│       ├── grafana-datasources.yaml
│       └── grafana-provisioning.yaml
├── terraform/                     # Terraform modules
│   └── modules/
│       └── monitoring/
│           ├── main.tf
│           ├── variables.tf
│           └── outputs.tf
├── dashboards/                    # Pre-built dashboards
├── alerting/                      # Alert rules and runbooks
├── docs/                          # Documentation
│   ├── README.md
│   ├── architecture.md
│   ├── installation.md
│   └── runbooks/
└── scripts/                       # Utility scripts
    └── setup-prerequisites.sh
```

## Installation

### Prerequisites

- Kubernetes 1.24+
- Helm 3.9+
- kubectl configured for your cluster
- AWS CLI (for AWS deployments)

### Steps

1. **Setup Prerequisites**
   ```bash
   ./scripts/setup-prerequisites.sh
   ```

2. **Create Namespace**
   ```bash
   kubectl apply -f NAMESPACE.yaml
   ```

3. **Install with Helm**
   ```bash
   helm install observability-stack . \
     --namespace monitoring \
     --values values.yaml \
     --values values-monitoring.yaml
   ```

4. **Verify**
   ```bash
   kubectl get pods -n monitoring
   kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
   ```

## Configuration

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `CLUSTER_NAME` | Kubernetes cluster name | cloudforge-prod |
| `ENVIRONMENT` | Environment name | production |
| `AWS_REGION` | AWS region | us-east-1 |
| `NAMESPACE` | Kubernetes namespace | monitoring |

### Terraform Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `project_name` | Project identifier | cloudforge |
| `environment` | Environment name | production |
| `metrics_retention_days` | Metrics retention | 365 |
| `logs_retention_days` | Logs retention | 365 |
| `traces_retention_days` | Traces retention | 90 |

## Usage

### Access Grafana

```bash
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
open http://localhost:3000
```

Default credentials:
- Username: admin
- Password: (from GRAFANA_ADMIN_PASSWORD or default)

### Access Prometheus UI

```bash
kubectl port-forward -n monitoring svc/prometheus-kube-prometheus-prometheus 9090:9090
open http://localhost:9090
```

### Access Alertmanager UI

```bash
kubectl port-forward -n monitoring svc/alertmanager-main 9093:9093
open http://localhost:9093
```

## Observability Patterns

This stack follows the observability patterns defined in the `observability-and-instrumentation` skill:

- **RED Method**: Rate, Errors, Duration for service-level metrics
- **USE Method**: Utilization, Saturation, Errors for system-level metrics
- **Structured Logging**: JSON-formatted logs with correlation IDs
- **SLO-based Alerting**: Error budget burn rate alerts

## Security

### TLS Configuration

All components use TLS:
- Metrics: mTLS between Prometheus and Thanos
- Logs: TLS between Promtail and Loki
- Traces: TLS between OTel Collector and Tempo
- UI: TLS termination via Ingress

### Authentication

- **Grafana**: OAuth2/OIDC integration
- **Prometheus**: Basic auth or OAuth proxy
- **Alertmanager**: Basic auth or OAuth proxy

### Network Policies

Zero-trust network policies restrict:
- Monitoring namespace access
- Cross-namespace communication
- Internet egress

## Monitoring Strategy

### RED Method Implementation

```promql
# Rate (requests per second)
sum(rate(http_requests_total[5m])) by (service)

# Errors (error rate)
sum(rate(http_requests_total{status=~"5.."}[5m])) by (service)

# Duration (p99 latency)
histogram_quantile(0.99, sum(rate(http_request_duration_seconds_bucket[5m])) by (le, service))
```

### SLO-Based Alerting

```promql
# Error budget burn rate alert
(
  slo:availability:ratio_rate5m < 0.999
  and
  slo:availability:ratio_rate30m < 0.999
)
```

## Cost Optimization

### Storage Tiering

- **0-30 days**: S3 Standard
- **30-90 days**: S3 Standard-IA
- **90+ days**: S3 Glacier Deep Archive

### Sampling

- Metrics: 100% (critical for debugging)
- Traces: 20% probabilistic + error-based
- Logs: Selective via labels

## Troubleshooting

### Common Issues

1. **Pods in CrashLoopBackOff**
   ```bash
   kubectl describe pod <pod-name> -n monitoring
   ```

2. **High Memory Usage**
   - Scale component replicas
   - Adjust resource limits
   - Review retention settings

3. **No Metrics Data**
   - Check service monitors
   - Verify scrape configs
   - Check network policies

### Getting Help

- **SRE Team**: sre@cloudforge.io
- **Documentation**: `/docs/`
- **Runbooks**: `/docs/runbooks/`
>>>>>>> 3f0780e (Add enterprise observability stack with Terraform automation)
