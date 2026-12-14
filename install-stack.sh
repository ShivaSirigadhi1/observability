#!/bin/bash
# Enterprise Observability Stack Installation Script
# This script deploys the complete monitoring stack to your Kubernetes cluster

set -e

# Configuration
CLUSTER_NAME="${CLUSTER_NAME:-cloudforge-prod}"
ENVIRONMENT="${ENVIRONMENT:-production}"
AWS_REGION="${AWS_REGION:-us-east-1}"
NAMESPACE="monitoring"

echo "=========================================="
echo "Enterprise Observability Stack Installer"
echo "=========================================="
echo "Cluster: ${CLUSTER_NAME}"
echo "Environment: ${ENVIRONMENT}"
echo "Region: ${AWS_REGION}"
echo "=========================================="

# Check prerequisites
check_prerequisites() {
    echo "Checking prerequisites..."

    if ! command -v kubectl &> /dev/null; then
        echo "ERROR: kubectl is not installed"
        exit 1
    fi

    if ! command -v helm &> /dev/null; then
        echo "ERROR: helm is not installed"
        exit 1
    fi

    if ! kubectl config current-context &> /dev/null; then
        echo "ERROR: No Kubernetes context configured"
        exit 1
    fi

    echo "Prerequisites OK"
}

# Create namespace
create_namespace() {
    echo "Creating monitoring namespace..."
    kubectl create namespace ${NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -
    kubectl label namespace ${NAMESPACE} environment=${ENVIRONMENT} tier=observability --overwrite
}

# Install S3 bucket for long-term storage (requires terraform apply)
install_terraform_modules() {
    echo "Installing Terraform modules..."

    if [ -f "modules/monitoring/main.tf" ]; then
        cd terraform
        terraform init
        terraform plan -var="environment=${ENVIRONMENT}" -var="region=${AWS_REGION}" -var="cluster_name=${CLUSTER_NAME}"
        echo "Run 'terraform apply' to create S3 bucket and IAM roles"
    else
        echo "Terraform module not found. Skipping infrastructure provisioning."
    fi
}

# Add Helm repositories
add_helm_repos() {
    echo "Adding Helm repositories..."
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo add grafana https://grafana.github.io/helm-charts
    helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts
    helm repo add bitnami https://charts.bitnami.com/bitnami
    helm repo update
}

# Install kube-prometheus-stack
install_prometheus_stack() {
    echo "Installing Prometheus Stack..."

    helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
        --namespace ${NAMESPACE} \
        --set prometheus.enabled=true \
        --set prometheus.prometheusSpec.replicas=2 \
        --set prometheus.prometheusSpec.retention=30d \
        --set prometheus.prometheusSpec.externalLabels.cluster=${CLUSTER_NAME} \
        --set prometheus.prometheusSpec.externalLabels.environment=${ENVIRONMENT} \
        --set alertmanager.enabled=true \
        --set alertmanager.replicas=3 \
        --set prometheus.prometheusSpec.resources.requests.memory=512Mi \
        --set prometheus.prometheusSpec.resources.limits.memory=1Gi \
        --set alertmanager.alertmanagerSpec.resources.requests.memory=256Mi \
        --set alertmanager.alertmanagerSpec.resources.limits.memory=512Mi \
        --set grafana.enabled=true \
        --set grafana.serverConfig.root_url=%(protocol)s://grafana.${CLUSTER_NAME}.com \
        --set grafana.adminPassword="${GRAFANA_PASSWORD:-changeme}" \
        --set grafana.replicas=2 \
        --set grafana.persistence.enabled=true \
        --set grafana.persistence.size=10Gi
}

# Install Loki
install_loki() {
    echo "Installing Loki..."

    helm upgrade --install loki-stack grafana/loki-stack \
        --namespace ${NAMESPACE} \
        --set loki.enabled=true \
        --set loki.replicaCount=3 \
        --set loki.storage.type=S3 \
        --set loki.storage.bucketNames.chunks=cloudforge-${ENVIRONMENT}-observability \
        --set loki.storage.s3.endpoint=s3.amazonaws.com \
        --set loki.storage.s3.region=${AWS_REGION} \
        --set promtail.enabled=true \
        --set promtail.replicaCount=1 \
        --set loki.resources.requests.memory=512Mi \
        --set loki.resources.limits.memory=1Gi
}

# Install Tempo
install_tempo() {
    echo "Installing Tempo..."

    helm upgrade --install tempo grafana/tempo \
        --namespace ${NAMESPACE} \
        --set tempo.enabled=true \
        --set tempo.replicaCount=3 \
        --set tempo.storage.type=S3 \
        --set tempo.storage.s3.bucket=cloudforge-${ENVIRONMENT}-observability \
        --set tempo.storage.s3.endpoint=s3.amazonaws.com \
        --set tempo.storage.s3.region=${AWS_REGION} \
        --set tempo.resources.requests.memory=512Mi \
        --set tempo.resources.limits.memory=1Gi
}

# Install OpenTelemetry Collector
install_otel_collector() {
    echo "Installing OpenTelemetry Collector..."

    helm upgrade --install opentelemetry-collector open-telemetry/opentelemetry-collector \
        --namespace ${NAMESPACE} \
        --set mode=gateway \
        --set replicas=2 \
        --set config.receivers.otlp.protocols.grpc.endpoint=0.0.0.0:4317 \
        --set config.receivers.otlp.protocols.http.endpoint=0.0.0.0:4318 \
        --set config.processors.batch.send_batch_size=8192 \
        --set config.processors.memory_limiter.check_interval=1s \
        --set config.processors.memory_limiter.limit_mib=1024 \
        --set config.exporters.prometheus.endpoint=0.0.0.0:8889 \
        --set config.exporters.loki.endpoint=http://loki.monitoring.svc:3100/loki/api/v1/push \
        --set config.exporters.otlp.endpoint=tempo.monitoring.svc:4317 \
        --set controller.container.resources.requests.memory=512Mi \
        --set controller.container.resources.limits.memory=1Gi
}

# Install Thanos
install_thanos() {
    echo "Installing Thanos..."

    helm upgrade --install thanos bitnami/thanos \
        --namespace ${NAMESPACE} \
        --set store.enabled=true \
        --set query.enabled=true \
        --set receive.enabled=true \
        --set receive.replicaCount=2 \
        --set persistence.enabled=false \
        --set store.resources.requests.memory=512Mi \
        --set store.resources.limits.memory=1Gi \
        --set query.resources.requests.memory=512Mi \
        --set query.resources.limits.memory=1Gi
}

# Verify installation
verify_installation() {
    echo "Verifying installation..."

    echo "Checking pods..."
    kubectl get pods -n ${NAMESPACE}

    echo ""
    echo "Checking services..."
    kubectl get services -n ${NAMESPACE}

    echo ""
    echo "Checking ingresses..."
    kubectl get ingress -n ${NAMESPACE} 2>/dev/null || echo "No ingresses found"

    echo ""
    echo "=========================================="
    echo "Installation Complete!"
    echo "=========================================="
    echo ""
    echo "Access your services:"
    echo "- Grafana: https://grafana.${CLUSTER_NAME}.com"
    echo "- Prometheus: https://prometheus.${CLUSTER_NAME}.com"
    echo "- Alertmanager: https://alertmanager.${CLUSTER_NAME}.com"
    echo ""
    echo "Next Steps:"
    echo "1. Configure DNS records for *.${CLUSTER_NAME}.com"
    echo "2. Apply TLS certificates"
    echo "3. Import dashboards from /dashboards/"
    echo "4. Configure alerting rules"
    echo "5. Set up runbooks"
    echo ""
}

# Main execution
main() {
    check_prerequisites
    create_namespace
    add_helm_repos

    echo ""
    echo "Phase 1: Core Monitoring Stack"
    echo "================================"
    install_prometheus_stack
    install_thanos

    echo ""
    echo "Phase 2: Log & Trace Collection"
    echo "================================"
    install_loki
    install_tempo
    install_otel_collector

    verify_installation
}

# Run main function if script is executed
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi