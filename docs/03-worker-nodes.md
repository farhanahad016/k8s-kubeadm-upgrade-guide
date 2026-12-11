# Upgrade the worker nodes

Finish the [control plane](02-control-plane.md) first. Do **one worker at a time** so pods have somewhere to go.

## 1. Drain (on the control plane)

```bash
kubectl drain c1-w1 --ignore-daemonsets --delete-emptydir-data
```

- `--delete-emptydir-data` is needed for pods with `emptyDir` volumes (such as metrics-server). That data is lost.
- If drain refuses because of pods with no controller, `--force` deletes them **permanently**.

## 2. Upgrade kubeadm and the node config (on the worker)

```bash
ssh root@c1-w1
TARGET=1.31
mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v$TARGET/deb/Release.key \
  | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v$TARGET/deb/ /" \
  > /etc/apt/sources.list.d/kubernetes.list
apt-get update
VERSION=$(apt-cache madison kubeadm | awk 'NR==1{print $3}')
apt-mark unhold kubeadm
apt-get install -y kubeadm=$VERSION
apt-mark hold kubeadm
kubeadm upgrade node          # runs on the WORKER
```

## 3. Upgrade kubelet and kubectl (still on the worker)

```bash
apt-mark unhold kubelet kubectl
apt-get install -y kubelet=$VERSION kubectl=$VERSION
apt-mark hold kubelet kubectl
systemctl daemon-reload
systemctl restart kubelet
kubelet --version
exit
```

## 4. Uncordon (on the control plane)

```bash
kubectl uncordon c1-w1
kubectl get nodes
```

Wait for `Ready`, then repeat for `c1-w2`.
