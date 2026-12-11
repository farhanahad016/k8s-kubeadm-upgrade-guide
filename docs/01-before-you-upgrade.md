# Before you upgrade

Run on the control plane unless stated otherwise.

## 1. Check the cluster

```bash
kubectl get nodes -o wide     # all Ready? note the container runtime version
kubectl get pods -A           # anything already broken?
kubeadm version
```

## 2. Snapshot the VMs

In Proxmox, snapshot all VMs of the cluster together (ideally while powered off).

## 3. Back up etcd and cluster config

```bash
STAMP=$(date +%F-%H%M)
mkdir -p /root/etcd-backups
kubectl -n kube-system exec etcd-$(hostname) -- etcdctl \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key \
  snapshot save /var/lib/etcd/snapshot-$STAMP.db
mv /var/lib/etcd/snapshot-$STAMP.db /root/etcd-backups/
cp -a /etc/kubernetes /root/etcd-backups/kubernetes-$STAMP
```

These backups contain secrets and keys. **Never commit them.**

## 4. Version-specific checks

Read the [release notes](https://kubernetes.io/releases/) of the target version.

| Before | Check (on every node) | Command |
|---|---|---|
| 1.35 | cgroup v2 (kubelet refuses v1 by default) | `stat -fc %T /sys/fs/cgroup` → `cgroup2fs` |
| 1.36 | containerd 2.x (1.35 is the last release supporting 1.x) | `containerd --version` |
| Every hop | CNI (Flannel or Calico) supports the target version | Check the CNI's docs |

Releases up to 1.34 are end of life (December 2026). Keep going until you reach a supported one.
