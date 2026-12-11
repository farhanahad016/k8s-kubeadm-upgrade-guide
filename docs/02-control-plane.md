# Upgrade the control plane

Example: 1.30 → 1.31. Change `TARGET` for each hop. Run as root on `c1-cp1`, in one shell.

## 1. Point apt at the new minor

Each minor version has its own repository.

```bash
TARGET=1.31
mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v$TARGET/deb/Release.key \
  | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v$TARGET/deb/ /" \
  > /etc/apt/sources.list.d/kubernetes.list
apt-get update
```

## 2. Upgrade kubeadm

```bash
apt-cache madison kubeadm                       # newest is listed first
VERSION=$(apt-cache madison kubeadm | awk 'NR==1{print $3}')
echo $VERSION                                   # e.g. 1.31.x-1.1
apt-mark unhold kubeadm
apt-get install -y kubeadm=$VERSION
apt-mark hold kubeadm
kubeadm version
```

## 3. Apply the upgrade

```bash
kubeadm upgrade plan
kubeadm upgrade apply v${VERSION%-*}
```

## 4. Upgrade kubelet and kubectl

```bash
kubectl drain c1-cp1 --ignore-daemonsets
apt-mark unhold kubelet kubectl
apt-get install -y kubelet=$VERSION kubectl=$VERSION
apt-mark hold kubelet kubectl
systemctl daemon-reload
systemctl restart kubelet
kubectl uncordon c1-cp1
kubectl get nodes
```

Expected: `c1-cp1` shows the new version; workers still show the old one.
With a single control plane, the API is briefly unavailable during the upgrade.
