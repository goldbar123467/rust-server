# AWS Infrastructure Setup for Rust Server

## Overview

This document describes the AWS infrastructure required to run a 100-player Rust dedicated server.

## Instance Specifications

| Resource | Specification | Rationale |
|----------|---------------|-----------|
| Instance Type | c5.2xlarge | 8 vCPU, 16GB RAM - optimal for 100 players |
| OS | Ubuntu 22.04 LTS | Long-term support, SteamCMD compatibility |
| Root Volume | 100GB gp3 | OS + Rust server binaries |
| Data Volume | 50GB gp3 | World saves, logs, backups |
| Network | Up to 10 Gbps | Sufficient for 100 concurrent players |

## Cost Estimate (us-east-1)

| Component | Monthly Cost (approx) |
|-----------|----------------------|
| c5.2xlarge (on-demand) | ~$245 |
| c5.2xlarge (1yr reserved) | ~$155 |
| 150GB gp3 EBS | ~$12 |
| Elastic IP | ~$3.60 |
| Data Transfer (1TB) | ~$90 |
| **Total (on-demand)** | **~$350/month** |

## Security Groups

### rust-server-sg

| Port | Protocol | Source | Description |
|------|----------|--------|-------------|
| 28015 | UDP | 0.0.0.0/0 | Rust game client connections |
| 28016 | TCP | 0.0.0.0/0 | RCON remote console |
| 28082 | TCP | 0.0.0.0/0 | Rust+ companion app |
| 22 | TCP | Your IP/32 | SSH access (restrict to admin IPs) |

## Network Architecture

```
                    ┌─────────────────────────────────────────────────────┐
                    │                   VPC (10.0.0.0/16)                 │
                    │  ┌───────────────────────────────────────────────┐  │
                    │  │          Public Subnet (10.0.1.0/24)          │  │
                    │  │                                               │  │
                    │  │  ┌─────────────────────────────────────────┐  │  │
Internet ───────────┼──┼──│           c5.2xlarge Instance           │  │  │
   │                │  │  │  ┌─────────────────────────────────┐    │  │  │
   │                │  │  │  │  Ubuntu 22.04 + Rust DS + Oxide │    │  │  │
   │                │  │  │  └─────────────────────────────────┘    │  │  │
   │                │  │  │                                         │  │  │
   │                │  │  │  EBS: 100GB gp3 + 50GB gp3              │  │  │
   │                │  │  └─────────────────────────────────────────┘  │  │
   │                │  └───────────────────────────────────────────────┘  │
   │                │                        │                            │
   │                │                 Internet Gateway                    │
   │                └────────────────────────┼────────────────────────────┘
   │                                         │
   └─────────────────────────────────────────┘
                                    Elastic IP
```

## Manual Setup Steps

### 1. Create VPC

```bash
# Create VPC
aws ec2 create-vpc --cidr-block 10.0.0.0/16 --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=rust-server-vpc}]'

# Enable DNS hostnames
aws ec2 modify-vpc-attribute --vpc-id <vpc-id> --enable-dns-hostnames
```

### 2. Create Subnet and Internet Gateway

```bash
# Create public subnet
aws ec2 create-subnet --vpc-id <vpc-id> --cidr-block 10.0.1.0/24 --availability-zone us-east-1a

# Create and attach internet gateway
aws ec2 create-internet-gateway
aws ec2 attach-internet-gateway --vpc-id <vpc-id> --internet-gateway-id <igw-id>

# Create route table with internet route
aws ec2 create-route-table --vpc-id <vpc-id>
aws ec2 create-route --route-table-id <rtb-id> --destination-cidr-block 0.0.0.0/0 --gateway-id <igw-id>
aws ec2 associate-route-table --subnet-id <subnet-id> --route-table-id <rtb-id>
```

### 3. Create Security Group

```bash
# Create security group
aws ec2 create-security-group --group-name rust-server-sg --description "Rust dedicated server" --vpc-id <vpc-id>

# Add rules
aws ec2 authorize-security-group-ingress --group-id <sg-id> --protocol udp --port 28015 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id <sg-id> --protocol tcp --port 28016 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id <sg-id> --protocol tcp --port 28082 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id <sg-id> --protocol tcp --port 22 --cidr <your-ip>/32
```

### 4. Launch EC2 Instance

```bash
# Launch instance
aws ec2 run-instances \
  --image-id ami-0c7217cdde317cfec \  # Ubuntu 22.04 LTS
  --instance-type c5.2xlarge \
  --key-name <your-key-pair> \
  --security-group-ids <sg-id> \
  --subnet-id <subnet-id> \
  --block-device-mappings '[{"DeviceName":"/dev/sda1","Ebs":{"VolumeSize":100,"VolumeType":"gp3"}},{"DeviceName":"/dev/sdf","Ebs":{"VolumeSize":50,"VolumeType":"gp3"}}]' \
  --associate-public-ip-address \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=rust-server}]'
```

### 5. Allocate Elastic IP

```bash
# Allocate and associate EIP
aws ec2 allocate-address --domain vpc
aws ec2 associate-address --instance-id <instance-id> --allocation-id <eip-alloc-id>
```

## Post-Launch Configuration

1. SSH into the instance:
   ```bash
   ssh -i <key.pem> ubuntu@<elastic-ip>
   ```

2. Mount data volume:
   ```bash
   sudo mkfs -t ext4 /dev/nvme1n1
   sudo mkdir -p /opt/rust-server
   sudo mount /dev/nvme1n1 /opt/rust-server
   echo '/dev/nvme1n1 /opt/rust-server ext4 defaults,nofail 0 2' | sudo tee -a /etc/fstab
   ```

3. Clone project and run install:
   ```bash
   git clone <your-repo> ~/rust-server
   sudo ~/rust-server/scripts/install.sh
   ```

## Terraform Alternative

Use the Terraform configuration in `infrastructure/` for automated provisioning:

```bash
cd infrastructure/environments/prod
terraform init
terraform plan
terraform apply
```

## Monitoring

- CloudWatch metrics: CPU, Network, Disk
- Set alarms for CPU > 80% sustained
- Monitor EBS burst balance
