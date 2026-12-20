# Deploy an Application Using the Kubernetes Dashboard

Course-end project for **Container Orchestration Using Kubernetes**.

A multi-tier **WordPress + MySQL** application is deployed on a single-node **kubeadm** cluster (Hetzner Cloud, Ubuntu), with a dedicated namespace, resource quotas, role-based access, NFS-backed persistent volumes, a Secret, a ConfigMap and the **Kubernetes Dashboard**.

> **Security note:** no passwords, tokens, join tokens or kubeconfig files are stored in this repository or shown in the screenshots. The real MySQL Secret is created with `kubectl create secret` and is never committed. The lab server has been deleted.

## Architecture

```
Browser --:30080--> Service wp (NodePort) --> Pod wp (WordPress)
                                                  |  DB host from ConfigMap, password from Secret
                                                  v
                                   Service mydb1 (ClusterIP :3306) --> Pod mydb1 (MySQL 8.0)

wp    --> PVC wp-pvc    --> PV wp-pv    --> NFS /srv/nfs/wordpress
mydb1 --> PVC mysql-pvc --> PV mysql-pv --> NFS /srv/nfs/mysql
```

| Component | Version |
|-----------|---------|
| Kubernetes (kubeadm, kubelet, kubectl) | v1.36.8 |
| containerd | v2.4.3 |
| Pod network | Flannel |
| Dashboard | v2.7.0 (archived project, installed from its manifest) |
| MySQL / WordPress | 8.0 / latest |

## Repository structure

| File | What it does | Task |
|------|--------------|------|
| `scripts/k8s-setup.sh` | Prepares a fresh Ubuntu server: NFS client, swap off, kernel modules, containerd, kubeadm/kubelet/kubectl, Helm | Setup, 5 |
| `scripts/nfs-server-setup.sh` | NFS server sharing `/srv/nfs` with 127.0.0.1 only | 4 |
| `k8s/00-namespace-quota.yaml` | Namespace `cep-project1`, ResourceQuota, LimitRange | Quotas |
| `k8s/01-rbac.yaml` | `cep-admin` (full) and `cep-viewer` (read-only) roles | Roles |
| `k8s/02-pv-nfs.yaml` | Two NFS PersistentVolumes | 6 |
| `k8s/03-pvc.yaml` | Two PersistentVolumeClaims | 6 |
| `k8s/04-configmap.yaml` | Non-secret settings for MySQL and WordPress | 8 |
| `k8s/secret.example.yaml` | Example only, placeholders | 7 |
| `k8s/05-mysql.yaml` | MySQL Deployment + ClusterIP Service `mydb1` | 1, 2 |
| `k8s/06-wordpress.yaml` | WordPress Deployment + NodePort Service `wp` (30080) | 1, 2 |
| `k8s/07-dashboard-admin.yaml` | Dashboard login account (token) | 3 |

## How to deploy (on a fresh Ubuntu server, as root)

```bash
git clone https://github.com/ckaltenbach904/k8s-wordpress-mysql-dashboard.git
cd k8s-wordpress-mysql-dashboard
bash scripts/k8s-setup.sh

kubeadm init --pod-network-cidr=10.244.0.0/16      # do not share the output (join token)
mkdir -p $HOME/.kube && cp /etc/kubernetes/admin.conf $HOME/.kube/config
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
kubectl taint nodes --all node-role.kubernetes.io/control-plane-

kubectl apply -f k8s/00-namespace-quota.yaml -f k8s/01-rbac.yaml
bash scripts/nfs-server-setup.sh
kubectl apply -f k8s/02-pv-nfs.yaml -f k8s/03-pvc.yaml

kubectl -n cep-project1 create secret generic mysql-secret \
  --from-literal=mysql-root-password="$(openssl rand -hex 16)" \
  --from-literal=mysql-password="$(openssl rand -hex 16)"
kubectl apply -f k8s/04-configmap.yaml
kubectl apply -f k8s/05-mysql.yaml
kubectl apply -f k8s/06-wordpress.yaml           # WordPress on http://<server-ip>:30080
```

**Dashboard** (reached only through an SSH tunnel):

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes-retired/dashboard/v2.7.0/aio/deploy/recommended.yaml
kubectl apply -f k8s/07-dashboard-admin.yaml
kubectl -n kubernetes-dashboard create token dashboard-admin --duration=2h
kubectl -n kubernetes-dashboard port-forward svc/kubernetes-dashboard 8443:443
# laptop: ssh -L 8443:127.0.0.1:8443 root@<server-ip>  ->  https://localhost:8443
```

> The Kubernetes Dashboard project was archived in January 2026 and its Helm repository no longer works. The archived v2.7.0 manifest still installs; **Headlamp** is the official successor.

## Screenshots

**01 – Hetzner server k8s-lab-fw running**
![](screenshots/01_hetzner_server.png)

**02 – GitHub repository with k8s/ and scripts/**
![](screenshots/02_github_repository.png)

**03 – Node setup finished (versions)**
![](screenshots/03_node_setup_finished.png)

**04 – Node Ready (kubectl get nodes -o wide)**
![](screenshots/04_node_ready.png)

**05 – kube-system pods running and cluster-info**
![](screenshots/05_kube_system_pods.png)

**06 – Namespace quota**
![](screenshots/06_namespace_quota.png)

**07 – Role checks (auth can-i)**
![](screenshots/07_role_checks.png)

**08 – NFS export and client mount (Tasks 4, 5)**
![](screenshots/08_nfs_export_and_mount.png)

**09 – File written through the NFS mount (Task 5)**
![](screenshots/09_nfs_client_test.png)

**10 – PVs and PVCs Bound (Task 6)**
![](screenshots/10_pv_pvc_bound.png)

**11 – Secret created, values hidden (Task 7)**
![](screenshots/11_secret.png)

**12 – ConfigMap wp-config (Task 8)**
![](screenshots/12_configmap.png)

**13 – Deployments and pods running (Task 1)**
![](screenshots/13_deployments_pods.png)

**14 – Services and curl test (Task 2)**
![](screenshots/14_services_curl.png)

**15 – WordPress site running (Task 2)**
![](screenshots/15_wordpress_site.png)

**16 – Kubernetes Dashboard: pods in cep-project1 (Task 3)**
![](screenshots/16_dashboard_pods.png)

**17 – MySQL pod deleted and recreated**
![](screenshots/17_pod_recreated.png)

**18 – Dashboard showing the recreated pod**
![](screenshots/18_dashboard_recreated_pod.png)

**19 – Data on the NFS share**
![](screenshots/19_data_on_nfs.png)

## Documents

- [Project writeup (PDF)](docs/Project%20Writeup%20-%20Kubernetes%20WordPress%20MySQL.pdf)
- [All screenshots (PDF)](docs/Screenshots%20-%20Kubernetes%20WordPress%20MySQL.pdf)
