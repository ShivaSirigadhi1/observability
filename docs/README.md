# Enterprise Observability Stack Documentation

This directory contains comprehensive documentation for the Enterprise Observability Stack.

## Directory Structure

```
docs/
├── README.md                          # This file
├── architecture.md                    # Architecture overview and diagrams
├── installation.md                    # Installation instructions
├── configuration.md                   # Configuration reference
├── runbooks/                          # Operational runbooks
│   ├── prometheus-recovery.md
│   ├── alertmanager-failover.md
│   ├── loki-backup-restore.md
│   └── otel-collector-upgrade.md
├── dashboards/                        # Pre-built dashboards
│   ├── platform-overview.json
│   ├── slo-dashboard.json
│   └── kubernetes-cluster.json
└── alerting/                          # Alert definitions
    ├── rules.yaml
    ├── runbooks/
    │   ├── high-error-rate.md
    │   ├── high-latency.md
    │   └── pod-crashlooping.md
    └── templates/
        └── slack-templates.yaml
```

## Quick Start

1. Review the architecture
2. Run the installation script: `./install-stack.sh`
3. Configure DNS and TLS
4. Import dashboards
5. Configure alerting

## Architecture

See [architecture.md](architecture.md) for detailed component diagrams and data flow.

## Installation

See [installation.md](installation.md) for installation instructions.

## Configuration

See [configuration.md](configuration.md) for configuration reference.

## Runbooks

See [runbooks/]() for operational procedures.