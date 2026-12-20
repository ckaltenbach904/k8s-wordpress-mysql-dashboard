#!/bin/bash
# Prepares a FRESH Ubuntu 24.04 server for a single-node kubeadm cluster.
# Run as root on the NEW Kubernetes server only (not on the Jenkins VPS).
set -euo pipefail
K8S_MINOR="${K8S_MINOR:-v1.36}"

echo "=== 1/6 Basic packages (incl. NFS client = Task 5) ==="
apt-get update
apt-get install -y apt-transport-https ca-certificates curl gpg nfs-common

echo "=== 2/6 Turn swap off (kubelet refuses to run with swap) ==="
swapoff -a
sed -i '/\sswap\s/ s/^/#/' /etc/fstab

echo "=== 3/6 Kernel modules and network settings for Kubernetes ==="
cat > /etc/modules-load.d/k8s.conf <<CONF
overlay
br_netfilter
CONF
modprobe overlay
modprobe br_netfilter
cat > /etc/sysctl.d/k8s.conf <<CONF
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
CONF
sysctl --system >/dev/null

echo "=== 4/6 Docker + containerd (container runtime) ==="
if ! command -v docker >/dev/null; then curl -fsSL https://get.docker.com | sh; fi
mkdir -p /etc/containerd
containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
systemctl restart containerd
systemctl enable containerd
grep -q "SystemdCgroup = true" /etc/containerd/config.toml && echo "OK: containerd uses systemd cgroups" || { echo "ERROR: SystemdCgroup not set"; exit 1; }

echo "=== 5/6 kubeadm, kubelet, kubectl ($K8S_MINOR) ==="
mkdir -p /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/deb/Release.key" | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/deb/ /" > /etc/apt/sources.list.d/kubernetes.list
apt-get update
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl
systemctl enable kubelet

echo "=== 6/6 Helm (installs the Dashboard) ==="
if ! command -v helm >/dev/null; then curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash; fi

echo "=== Versions ==="
containerd --version
kubeadm version -o short
kubectl version --client
helm version --short
echo "Server is ready for: kubeadm init"
