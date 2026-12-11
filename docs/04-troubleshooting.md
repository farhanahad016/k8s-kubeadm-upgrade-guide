# Troubleshooting

| Symptom | Check |
|---|---|
| Node `NotReady` | `systemctl status kubelet`, `journalctl -u kubelet -n 100` |
| Runtime errors | `systemctl status containerd`, `crictl ps -a` |
| apt cannot find the version | `/etc/apt/sources.list.d/kubernetes.list` points to the target minor |
| Package is "held back" | `apt-mark showhold`, then unhold |
| Drain hangs | `kubectl get pdb -A`; a PodDisruptionBudget may block eviction |
| Node stays `SchedulingDisabled` | `kubectl uncordon <node>` |
| `upgrade apply` failed | Fix the cause and run it again; it is safe to re-run |

**Rollback:** kubeadm has no supported downgrade command. Restore the Proxmox snapshots of all cluster VMs from the same point in time.

## Using the menu script

```bash
scp scripts/upgrade.sh root@c1-cp1:/root/
ssh -t root@c1-cp1 bash /root/upgrade.sh
```

Set up SSH keys from the control plane first (`ssh-keygen`, then `ssh-copy-id root@<worker-ip>`).
Try option 2 on one worker before using option 3, with snapshots in place.
