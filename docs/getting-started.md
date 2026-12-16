# Getting Started

This guide helps you choose and run your first lab.

## Choose a lab

- First defensive lab: `SOC-Labs/Wazuh-labs/beginner-lab`
- First offensive lab: `Penetration-Testing-Labs/reconnaissance-osint`

## Prerequisites

- Docker and Docker Compose
- Bash
- 6 GB RAM minimum for Wazuh beginner lab

## Run a lab

```sh
cd SOC-Labs/Wazuh-labs/beginner-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

## Validate everything

```sh
make validate
```

## Safety

Run labs only on systems you own or are authorized to test. Keep targets on isolated networks. Stop labs when finished.
