# Enterprise Observability Stack Installation

## Prerequisites

Before installing the observability stack, ensure you have:

1. **Kubernetes Cluster** - EKS, AKS, GKE, or on-premises
2. **kubectl** - Version 1.24+
3. **Helm** - Version 3.9+
4. **AWS CLI** (for AWS deployments) - Version 2+
5. **Terraform** (optional, for S3 bucket provisioning)

## Installation Phases

### Phase 1: Prerequisites Setup

```bash
# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/darwin/amd64/kubectl"
chmod +x kubectl
sudo mv kubectl /usr/local/bin/

# Install Helm
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Verify installation
kubectl version --client
helm version
```

### Phase 2: Infrastructure Provisioning (Optional)

If using AWS S3 for long-term storage:

```bash
# Navigate to terraform directory
cd terraform

# Initialize Terraform
terraform init

# Create terraform.tfvars
cat > terraform.tfvars <<EOF
environment = "production"
region = "us-east-1"
cluster_name = "cloudforge-prod"
EOF

# Plan
terraform plan

# Apply (creates S3 bucket and IAM roles)
terraform apply
```

### Phase 3: Monitoring Namespace

```bash
# Create monitoring namespace
kubectl create namespace monitoring

# Label namespace
kubectl label namespace monitoring environment=production tier=observability --overwrite
```

### Phase 4: Install Core Components

#### Option A: Using Installation Script (Recommended)

```bash
# Make script executable
chmod +x install-stack.sh

# Run installation
./install-stack.sh
```

#### Option B: Manual Installation

```bash
# Add Helm repositories
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# Install Prometheus Stack (core metrics and alerting)
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --set prometheus.enabled=true \
  --set prometheus.prometheusSpec.replicas=2 \
  --set prometheus.prometheusSpec.retention=30d \
  --set alertmanager.enabled=true \
  --set alertmanager.replicas=3 \
  --set grafana.enabled=true \
  --set grafana.adminPassword="your-secure-password"
```

### Phase 5: Loki (Logging)

```bash
helm upgrade --install loki-stack grafana/loki-stack \
  --namespace monitoring \
  --set loki.enabled=true \
  --set loki.replicaCount=3 \
  --set promtail.enabled=true \
  --set loki.persistence.enabled=true
```

### Phase 6: Tempo (Tracing)

```bash
helm upgrade --install tempo grafana/tempo \
  --namespace monitoring \
  --set tempo.enabled=true \
  --set tempo.replicaCount=3
```

### Phase 7: OpenTelemetry Collector

```bash
helm upgrade --install opentelemetry-collector open-telemetry/opentelemetry-collector \
  --namespace monitoring \
  --set mode=gateway \
  --set replicas=2
```

### Phase 8: Thanos (Long-term Storage)

```bash
helm upgrade --install thanos bitnami/thanos \
  --namespace monitoring \
  --set store.enabled=true \
  --set query.enabled=true \
  --set receive.enabled=true
```

## Verification

After installation, verify all components are running:

```bash
# Check pods
kubectl get pods -n monitoring

# Check services
kubectl get svc -n monitoring

# Port forward for local access
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
kubectl port-forward -n monitoring svc/prometheus-kube-prometheus-prometheus 9090:9090
kubectl port-forward -n monitoring svc/alertmanager-main 9093:9093
```

## Post-Installation Configuration

### 1. DNS Configuration

Configure DNS records for external access:
- `grafana.yourdomain.com` → Grafana service
- `prometheus.yourdomain.com` → Prometheus service  
- `alertmanager.yourdomain.com` → Alertmanager service

### 2. TLS Certificate

Apply wildcard certification:
```bash
# If using cert-manager
kubectl apply -f manifests/certificates.yaml
```

### 3. Import Dashboards

Import pre-built dashboards:
```bash
# Copy dashboard files
cp dashboards/*.json /var/lib/grafana/dashboards/

# Restart Grafana
kubectl rollout restart deployment -n monitoring kube-prometheus-stack-grafana
```

### 4. Validate Data Flow

Test data collection:
```bash
# Check OTel Collector
kubectl logs -n monitoring -l app.kubernetes.io/name=opentelemetry-collector

# Check Loki ingestion
curl -G "http://loki.monitoring.svc:3100/loki/api/v1/query?query={job=~\".+\"}"

# Check Tempo
curl -G "http://tempo.monitoring.svc:3200/api/traces?start=0&end=1"
```

## Troubleshooting

### Common Issues

1. **Pods in CrashLoopBackOff**
   ```bash
   kubectl describe pod <pod-name> -n monitoring
   kubectl logs <pod-name> -n monitoring
   ```

2. **High Memory Usage**
   - Scale up replicas
   - Adjust resource limits
   - Review retention settings

3. **No Metrics Data**
   - Check service monitors
   - Verify scrape configs
   - Check network policies

### Getting Help

- Check pod logs: `kubectl logs -n monitoring <pod-name>`
- Check events: `kubectl get events -n monitoring --sort-by=.metadata.creationTimestamp`
- Contact SRE team: sre@cloudforge.io