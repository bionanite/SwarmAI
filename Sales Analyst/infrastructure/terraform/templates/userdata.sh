#!/bin/bash

# ============================================================================
# EKS Worker Node Bootstrap Script
# Sales Analytics Platform - Multi-Tenant Configuration
# ============================================================================

set -o xtrace

# Set up logging
exec > >(tee /var/log/user-data.log|logger -t user-data -s 2>/dev/console) 2>&1

# Update the system
yum update -y

# Install additional packages for multi-tenant monitoring and security
yum install -y \
    amazon-cloudwatch-agent \
    amazon-ssm-agent \
    htop \
    iotop \
    jq \
    unzip \
    wget

# Configure CloudWatch agent for enhanced monitoring
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << 'EOF'
{
    "agent": {
        "metrics_collection_interval": 60,
        "run_as_user": "cwagent"
    },
    "metrics": {
        "namespace": "EKS/MultiTenant",
        "metrics_collected": {
            "cpu": {
                "measurement": [
                    "cpu_usage_idle",
                    "cpu_usage_iowait",
                    "cpu_usage_user",
                    "cpu_usage_system"
                ],
                "metrics_collection_interval": 60
            },
            "disk": {
                "measurement": [
                    "used_percent"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "diskio": {
                "measurement": [
                    "io_time"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "mem": {
                "measurement": [
                    "mem_used_percent"
                ],
                "metrics_collection_interval": 60
            }
        }
    },
    "logs": {
        "logs_collected": {
            "files": {
                "collect_list": [
                    {
                        "file_path": "/var/log/messages",
                        "log_group_name": "/aws/eks/${cluster_name}/system",
                        "log_stream_name": "{instance_id}/var/log/messages"
                    },
                    {
                        "file_path": "/var/log/kubelet/kubelet.log",
                        "log_group_name": "/aws/eks/${cluster_name}/kubelet",
                        "log_stream_name": "{instance_id}/kubelet"
                    }
                ]
            }
        }
    }
}
EOF

# Start CloudWatch agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
    -a fetch-config \
    -m ec2 \
    -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
    -s

# Enable SSM for remote management
systemctl enable amazon-ssm-agent
systemctl start amazon-ssm-agent

# Configure Docker daemon for multi-tenant workloads
mkdir -p /etc/docker
cat > /etc/docker/daemon.json << 'EOF'
{
    "log-driver": "json-file",
    "log-opts": {
        "max-size": "10m",
        "max-file": "3"
    },
    "storage-driver": "overlay2",
    "live-restore": true,
    "max-concurrent-downloads": 10,
    "max-concurrent-uploads": 5
}
EOF

# Set kernel parameters for container workloads
cat >> /etc/sysctl.conf << 'EOF'

# Container networking optimizations
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1

# File system optimizations for containers
fs.inotify.max_user_watches = 1048576
fs.inotify.max_user_instances = 8192

# Memory and swap optimizations
vm.swappiness = 1
vm.overcommit_memory = 1

# Network optimizations for multi-tenant workloads
net.core.somaxconn = 32768
net.ipv4.ip_local_port_range = 1024 65000
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 15
EOF

sysctl -p

# Configure kubelet for multi-tenant scenarios
mkdir -p /etc/kubernetes/kubelet
cat > /etc/kubernetes/kubelet/kubelet-config.json << 'EOF'
{
    "kind": "KubeletConfiguration",
    "apiVersion": "kubelet.config.k8s.io/v1beta1",
    "address": "0.0.0.0",
    "port": 10250,
    "readOnlyPort": 0,
    "cgroupDriver": "cgroupfs",
    "hairpinMode": "hairpin-veth",
    "serializeImagePulls": false,
    "featureGates": {
        "RotateKubeletServerCertificate": true,
        "CSIMigration": true
    },
    "clusterDomain": "cluster.local",
    "clusterDNS": ["169.254.20.10"],
    "evictionHard": {
        "memory.available": "256Mi",
        "nodefs.available": "10%",
        "nodefs.inodesFree": "5%"
    },
    "evictionSoft": {
        "memory.available": "512Mi",
        "nodefs.available": "15%"
    },
    "evictionSoftGracePeriod": {
        "memory.available": "1m",
        "nodefs.available": "1m"
    },
    "kubeReserved": {
        "cpu": "100m",
        "memory": "256Mi",
        "ephemeral-storage": "1Gi"
    },
    "systemReserved": {
        "cpu": "100m",
        "memory": "256Mi",
        "ephemeral-storage": "1Gi"
    },
    "maxPods": 110,
    "podsPerCore": 0,
    "enableControllerAttachDetach": true,
    "staticPodPath": "/etc/kubernetes/manifests",
    "syncFrequency": "1m",
    "fileCheckFrequency": "20s",
    "httpCheckFrequency": "20s",
    "nodeStatusUpdateFrequency": "10s",
    "nodeStatusReportFrequency": "1m",
    "imagePullProgressDeadline": "1m",
    "runtimeRequestTimeout": "2m",
    "volumeStatsAggPeriod": "1m",
    "authentication": {
        "anonymous": {
            "enabled": false
        },
        "webhook": {
            "enabled": true,
            "cacheTTL": "30s"
        },
        "x509": {
            "clientCAFile": "/etc/kubernetes/pki/ca.crt"
        }
    },
    "authorization": {
        "mode": "Webhook",
        "webhook": {
            "cacheAuthorizedTTL": "30s",
            "cacheUnauthorizedTTL": "30s"
        }
    },
    "serverTLSBootstrap": true
}
EOF

# Bootstrap the EKS worker node
/etc/eks/bootstrap.sh ${cluster_name} ${bootstrap_arguments} \
    --b64-cluster-ca ${cluster_ca} \
    --apiserver-endpoint ${cluster_endpoint} \
    --kubelet-extra-args '--config=/etc/kubernetes/kubelet/kubelet-config.json'

# Configure log rotation for container logs
cat > /etc/logrotate.d/docker-containers << 'EOF'
/var/lib/docker/containers/*/*.log {
    rotate 5
    daily
    compress
    size=10M
    missingok
    delaycompress
    copytruncate
}
EOF

# Install kubectl for debugging
curl -o /usr/local/bin/kubectl https://amazon-eks.s3.us-west-2.amazonaws.com/1.28.3/2023-11-14/bin/linux/amd64/kubectl
chmod +x /usr/local/bin/kubectl

# Create a local admin user for emergency access
useradd -m -s /bin/bash eks-admin
usermod -aG wheel eks-admin
mkdir -p /home/eks-admin/.kube

# Set up custom motd for multi-tenant environment
cat > /etc/motd << 'EOF'
===============================================================================
    Sales Analytics Platform - EKS Worker Node
    Multi-Tenant Kubernetes Environment
    
    Cluster: ${cluster_name}
    Environment: Production
    
    Security Notice: This system processes multi-tenant data.
    All activities are logged and monitored.
===============================================================================
EOF

# Configure rsyslog for centralized logging
cat >> /etc/rsyslog.conf << 'EOF'

# Send logs to CloudWatch
*.* @@127.0.0.1:25224
EOF

systemctl restart rsyslog

# Final cleanup and optimization
yum clean all
rm -rf /var/cache/yum
rm -rf /tmp/*

# Signal completion
/opt/aws/bin/cfn-signal -e $? --stack $AWS_DEFAULT_REGION --resource AutoScalingGroup --region $AWS_DEFAULT_REGION

echo "EKS Worker Node bootstrap completed successfully"