# Kubernetes Upgrade Guide (kubeadm, v1.29 → v1.37)

Step-by-step upgrade of my kubeadm home lab on Proxmox VE, one minor version at a time.
Lab build: [kubernetes-kubeadm-proxmox-lab](https://github.com/farhanahad016/kubernetes-kubeadm-proxmox-lab)

![Home lab diagram](images/lab-diagram.jpg)

## Progress (cluster c1: 1 control plane, 2 workers)

- [x] 1.29 → 1.30 (Here I did the everything manually, Go through this to understand how everything works)
- [x] 1.30 → 1.31 (Here I made a script from the steps I did manually before, Go through this to save time)
- [x] 1.31 → 1.32
- [ ] 1.32 → 1.33
- [ ] 1.33 → 1.34
- [ ] 1.34 → 1.35 (check cgroup v2 first)
- [ ] 1.35 → 1.36 (move to containerd 2.x first)
- [ ] 1.36 → 1.37

📂 [All hand notes](Hand%20Notes)

![c1 on v1.30.14](images/c1-nodes-v1.30.png)

## For Automation 
* Go through how we upgraded from 1.30 -> 1.31
![Automating c1 on v1.31.14](images/Automating-Upgrade-1.png)
![Automating c1 on v1.32.14](images/Automating-Upgrade-2.png)

## Rules

1. **Never skip a minor version.**
2. **Control plane first**, then workers **one at a time**.
3. **kubeadm first**, then kubelet and kubectl.
4. **Back up etcd** before every hop.
5. Do not start the next hop until every node is `Ready` on the same version.

| Node type | Order |
|---|---|
| Control plane | kubeadm → `upgrade apply` → drain → kubelet/kubectl → uncordon |
| Worker | drain → kubeadm → `upgrade node` → kubelet/kubectl → uncordon |

## Contents

1. [Before you upgrade](docs/01-before-you-upgrade.md)
2. [Control plane](docs/02-control-plane.md)
3. [Worker nodes](docs/03-worker-nodes.md)
4. [Troubleshooting](docs/04-troubleshooting.md)
5. [Menu script](scripts/upgrade.sh)
6. [Original hand note](notes/original-hand-note.md)
